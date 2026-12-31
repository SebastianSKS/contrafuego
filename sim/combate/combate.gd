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
## Metros entre un edificio y el lugar ordenado para entender que lo mandaron por él.
const A_SUS_PUERTAS := 6.0
## Fracción de la precisión que se pierde al alcance máximo.
const PERDIDA_POR_DISTANCIA := 0.5
## Metros que se desvía, como mucho, un disparo fallado.
const DESVIO := 1.4
## Puntería que se pierde con supresión completa.
const PERDIDA_POR_SUPRESION := 0.6
## Metros alrededor del impacto donde el disparo asusta.
const RADIO_SUPRESION := 2.0
## Tras este tiempo sin disparos cerca, empieza a reponerse.
const TICKS_CLAVADA := Simulacion.TICKS_POR_SEGUNDO
## Supresión que se quita por segundo.
const REPOSICION := 0.3
## Un vehículo es un blanco grande.
const PUNTERIA_A_VEHICULO := 1.8
## Coseno desde el que un tiro entra por detrás: los 120 grados de la espalda.
const POR_DETRAS := -0.5
## Hace que un candidato quede después de todos los preferidos al ordenarlos.
const ULTIMO := 1 << 60
## Disparar delata a quien se escondía: el rival lo ve este tiempo.
const TICKS_DELATADO := 3 * Simulacion.TICKS_POR_SEGUNDO
## Y tarda esto sin disparar en volver a esconderse.
const TICKS_PARA_ESCONDERSE := 5 * Simulacion.TICKS_POR_SEGUNDO
## Un dron es chico, rápido y solo se le tira de cerca.
const PUNTERIA_A_DRON := 0.3
const ALCANCE_A_DRON := 32.0
## Lo mismo para un arma antiaérea, que además le acierta mejor a lo grande.
const PUNTERIA_AEREA := 1.2
const PUNTERIA_AEREA_A_DRON := 0.45
const TICKS_AVISO_FLANCO := 2 * Simulacion.TICKS_POR_SEGUNDO
## Coseno desde el que un tiro entra de frente: los 90 grados de la proa.
const DE_FRENTE := 0.7
## Fracción del daño que se pierde en la orilla de una explosión.
const PERDIDA_EN_LA_ORILLA := 0.6
## Lo que alcanza el susto de una explosión, respecto a su radio.
const SUSTO := 1.5
## Segundos que un tiro indirecto tarda de más en subir y bajar.
const SUBIDA := 1.0
## Desvío a quemarropa, como parte del que tiene al alcance máximo.
const DESVIO_CERCANO := 0.5
## Si nadie de su bando ve dónde cae, se desvía esto de más.
const A_CIEGAS := 2.0
## Tiros de una orden de bombardear.
const SALVA := 4
## Un blanco en movimiento casi siempre se escapa: vale menos.
const VALE_EN_MARCHA := 0.4
## Ráfagas de una orden de suprimir, y lo que duran entonces las pausas entre una y otra.
const RAFAGAS := 12
const SOSTENIDO := 0.5
## Quien está clavado en un lugar que barren tarda estas veces más entre sus propias ráfagas:
## casi no se asoma. Le dura esto después del último tiro.
const SIN_ASOMARSE := 2.0
const TICKS_BARRIDA := 2 * Simulacion.TICKS_POR_SEGUNDO
## A quien se le acerque más que esto le tira aunque esté barriendo otro lugar.
const ENCIMA := 12.0
## Metros de una bala que barre a quien puede darle de casualidad.
const ROCE := 0.45
## Lo que una ametralladora le sigue tirando a donde se le escondió su blanco.
const TICKS_INSISTE := 3 * Simulacion.TICKS_POR_SEGUNDO

## Solo tiene valor durante avanzar(). Guardarla siempre crearía un ciclo de
## referencias y la memoria de la partida nunca se liberaría.
var _sim: Simulacion
## Por bando, las unidades del otro. Se arma al empezar cada tick.
var _enemigos: Array[Array] = []
var _azar := RandomNumberGenerator.new()
## Proyectiles en vuelo: {llega, objetivo, dano, dano_casa, acierta, hasta...}.
var _en_vuelo: Array[Dictionary] = []


func _init(con_semilla: int) -> void:
	_azar.seed = con_semilla


func semilla() -> int:
	return _azar.seed


func estado() -> Array:
	return [_azar.state, _en_vuelo]


func avanzar(simulacion: Simulacion) -> void:
	_sim = simulacion
	_separar_bandos()
	_resolver_vuelos()
	for unidad in _sim.unidades:
		if (_sim.tick + unidad.id) % TICKS_ENTRE_MIRADAS == 0:
			_mirar(unidad)
			_decidir(unidad)
	for unidad in _sim.unidades:
		if unidad.supresion > 0.0 and _sim.tick > unidad.bajo_fuego_en + TICKS_CLAVADA:
			unidad.supresion = maxf(
				unidad.supresion - REPOSICION * Escalafon.temple(unidad) * Simulacion.DURACION_TICK, 0.0)
		if not unidad.camina() and unidad.frente != Vector2.ZERO:
			_mirar_al_frente(unidad)
		elif unidad.datos.es_vehiculo and not unidad.camina():
			_encarar(unidad)
		if unidad.datos.arma.preparacion > 0.0 and unidad.camina():
			unidad.listo_en = maxi(unidad.listo_en,
				_sim.tick + roundi(unidad.datos.arma.preparacion * Simulacion.TICKS_POR_SEGUNDO))
		if bombardea(unidad):
			if _sim.tick >= unidad.listo_en:
				_bombardear(unidad)
		elif _le_toca_barrer(unidad):
			if _sim.tick >= unidad.listo_en:
				_barrer(unidad)
		elif (unidad.objetivo or en_salva(unidad, _sim.tick)) and _sim.tick >= unidad.listo_en and unidad.atiende == 0 and unidad.dron == 0 and not unidad.sujeta \
				and (unidad.labora == 0 or unidad.camina() or unidad.tarea and unidad.tarea.tipo == Orden.Tipo.ATRINCHERARSE):
			_disparar(unidad)
	for edificio in _sim.edificios:
		if edificio.dispara():
			_atender_fortin(edificio)
		if edificio.vida > 0.0 and edificio.terminado():
			_vigilar(edificio)
	for nave in _sim.aviacion.naves:
		if nave.datos.arma and nave.vida > 0.0 and not nave.regresa:
			_atender_helicoptero(nave)
	_sim.retirar_bajas()
	_enemigos.clear()
	_sim = null


func _separar_bandos() -> void:
	var de_cero: Array[Unidad] = []
	var de_uno: Array[Unidad] = []
	for unidad in _sim.unidades:
		if unidad.bando == 0:
			de_cero.append(unidad)
		else:
			de_uno.append(unidad)
	_enemigos = [de_uno, de_cero]


## Si desde ese sitio el punto no queda ni muy lejos ni muy cerca para su arma.
static func a_distancia(unidad: Unidad, sitio: Vector2, punto: Vector2) -> bool:
	var lejos := sitio.distance_to(punto)
	return lejos <= unidad.alcance() and lejos >= unidad.datos.arma.alcance_minimo


## A media salva: los cohetes que faltan salen seguidos y van a donde el primero, aunque ya no vea a nadie.
static func en_salva(unidad: Unidad, tick: int) -> bool:
	var arma := unidad.datos.arma
	return arma.indirecta and unidad.disparos_restantes > 0 and not unidad.sin_fuego \
		and tick - unidad.disparo_en <= ceili(arma.intervalo * Simulacion.TICKS_POR_SEGUNDO) + 1


## Metros a la redonda que abarca lo que tira de una vez.
static func abarca(arma: DatosArma) -> float:
	return arma.radio_explosion if arma.disparos_por_rafaga == 1 else arma.dispersion


## Si está en su puesto cumpliendo una orden de bombardear.
static func bombardea(unidad: Unidad) -> bool:
	return unidad.tarea != null and unidad.tarea.tipo == Orden.Tipo.BOMBARDEAR and not unidad.camina() \
		and a_distancia(unidad, unidad.posicion, unidad.tarea.destino)


## Si está en su puesto cumpliendo una orden de suprimir.
static func barre(unidad: Unidad) -> bool:
	return unidad.tarea != null and unidad.tarea.tipo == Orden.Tipo.SUPRIMIR and not unidad.camina()


## Lo que se barre al suprimir un lugar. Si ahí hay una casa o un edificio, su pared de ese lado.
static func lo_que_barre(sim: Simulacion, desde: Vector2, lugar: Vector2) -> Vector2:
	var pared: Construccion = sim.casa_en(lugar)
	if pared == null:
		for edificio in sim.edificios:
			if edificio.vida > 0.0 and edificio.alcanzada_en(lugar):
				pared = edificio
	return pared.fachada(desde) if pared else lugar


## Si desde donde está, o desde otra ventana de su casa, ve ese lugar y lo alcanza.
static func puede_barrer(sim: Simulacion, unidad: Unidad, lugar: Vector2) -> bool:
	if unidad.dentro:
		return sim.guarnicion.ventana_hacia(sim, unidad, lugar) != Vector2.INF
	return unidad.posicion.distance_to(lugar) <= unidad.alcance() and sim.mapa.vista_libre(unidad.posicion, lugar)


## Si le tira a un lugar y no a alguien: porque se lo ordenaron o porque su blanco se le
## acaba de esconder.
func _le_toca_barrer(unidad: Unidad) -> bool:
	if unidad.datos.arma.barrido <= 0.0 or unidad.sujeta:
		return false
	if barre(unidad):
		var suyo := _sim.unidad(unidad.objetivo)
		return suyo == null or unidad.posicion.distance_to(suyo.posicion) > ENCIMA
	return unidad.objetivo == 0 and _sim.tick < unidad.insiste_hasta and not unidad.camina()


## Si puede acertarle desde donde está: a su alcance y sin nada en medio, salvo
## que su arma tire por encima.
func _a_tiro(unidad: Unidad, blanco: Unidad) -> bool:
	if unidad.dentro:
		return _sim.guarnicion.ventana_para(_sim, unidad, blanco.id) != Vector2.INF
	if blanco.dentro and Guarnicion.junto_a(_sim.casa(blanco.dentro), unidad.posicion):
		# Le tira por la puerta, esté en la ventana que esté.
		return true
	return a_distancia(unidad, unidad.posicion, blanco.posicion) \
		and (unidad.datos.arma.indirecta or _sim.mapa.vista_libre(unidad.posicion, blanco.posicion))


func _pared_a_tiro(unidad: Unidad, pared: Construccion) -> bool:
	if unidad.dentro:
		return _sim.guarnicion.ventana_para(_sim, unidad, pared.id) != Vector2.INF
	if unidad.datos.arma.indirecta:
		return a_distancia(unidad, unidad.posicion, pared.centro())
	var fachada := pared.fachada(unidad.posicion)
	return unidad.posicion.distance_to(fachada) <= unidad.alcance() \
		and _sim.mapa.vista_libre(unidad.posicion, fachada)


## Descubre enemigos y elige a quién apuntar.
func _mirar(unidad: Unidad) -> void:
	var lugar := unidad.posicion
	# Los de tiro indirecto eligen aparte: aquí solo descubren.
	var alcance := 0.0 if unidad.datos.arma.indirecta else unidad.alcance()
	var vision := unidad.vision()
	var recien_visto := _sim.tick + TICKS_RECUERDO / 2
	var enemigos: Array[Unidad] = _enemigos[unidad.bando]
	# Quien está en una casa mira por todas sus ventanas.
	var casa := _sim.casa(unidad.dentro) if unidad.dentro else null
	# Un número por candidato, para ordenarlos rápido: distancia, puesto en la
	# lista y, en el último bit, si ya se comprobó que lo ve.
	var candidatos: PackedInt64Array = []
	for i in enemigos.size():
		var otra := enemigos[i]
		if casa:
			lugar = casa.fachada(otra.posicion)
		var distancia := lugar.distance_to(otra.posicion)
		if distancia > vision:
			continue
		# Si un compañero lo acaba de ver, no hace falta comprobarlo otra vez.
		var comprobado := 0
		if (otra.dentro or otra.datos.sigilo > 0.0) and distancia > sigilo_de(otra) and escondida(_sim, otra):
			# Mirar no basta para dar con él. Si algo lo delató, sí se le puede tirar.
			if not _sim.es_visible(otra):
				continue
		elif otra.visto_hasta < recien_visto:
			if not _sim.mapa.vista_libre(lugar, otra.posicion):
				continue
			otra.visto_hasta = _sim.tick + TICKS_RECUERDO
			# Desde una casa falta saber si hay una ventana libre de ese lado.
			comprobado = int(casa == null)
		if distancia <= alcance:
			candidatos.append((int(distancia * 1000000.0) << 17) | (i << 1) | comprobado
				| (0 if prefiere(unidad, otra) else ULTIMO))
	for edificio in _sim.edificios:
		if not edificio.descubierto and edificio.bando != unidad.bando:
			if casa:
				lugar = casa.fachada(edificio.centro())
			var fachada := edificio.fachada(lugar)
			edificio.descubierto = lugar.distance_to(fachada) <= vision \
				and _sim.mapa.vista_libre(lugar, fachada)
	var antes := _sim.unidad(unidad.objetivo)
	if unidad.sin_fuego or Repliegue.va(unidad):
		unidad.objetivo = 0
	elif unidad.datos.arma.indirecta:
		unidad.objetivo = _elegir_blanco_lejano(unidad, enemigos)
	else:
		unidad.objetivo = _elegir_blanco(unidad, enemigos, candidatos)
	if casa and unidad.objetivo:
		_sim.guarnicion.asomarse(_sim, unidad, unidad.objetivo)
	if unidad.objetivo == 0 and antes and antes.vida > 0.0 and unidad.datos.arma.barrido > 0.0 and not unidad.sin_fuego \
			and not Repliegue.va(unidad):
		unidad.insiste_hasta = _sim.tick + TICKS_INSISTE


func _elegir_blanco(unidad: Unidad, enemigos: Array[Unidad], candidatos: PackedInt64Array) -> int:
	# Primero el que ordenaron, luego el que tiene clavado a un compañero que pide ayuda, el
	# que ya tenía y al final el más cercano.
	# Los edificios, solo si no queda nadie que pueda devolver el fuego.
	var ordenado := unidad.tarea.objetivo if unidad.tarea and unidad.tarea.tipo == Orden.Tipo.ATACAR else 0
	var pedido := _sim.construccion(ordenado)
	if pedido and _pared_a_tiro(unidad, pedido):
		return ordenado
	if unidad.datos.arma.alcance_aereo > 0.0 and ordenado == 0:
		# Lo antiaéreo es para lo que vuela. Lo demás, cuando el cielo está limpio.
		var arriba := _volador_a_tiro(unidad)
		if arriba:
			return arriba.id
	candidatos.sort()
	for id: int in [ordenado, unidad.pedido if _sim.tick < unidad.pedido_hasta else 0, unidad.objetivo]:
		var blanco := _sim.unidad(id)
		# Suelta al que tenía si aparece otro para el que su arma sí sirve.
		if id != ordenado and blanco and not prefiere(unidad, blanco) \
				and not candidatos.is_empty() and candidatos[0] < ULTIMO:
			continue
		if blanco and _sim.es_visible(blanco) and _a_tiro(unidad, blanco):
			return id
	for candidato in candidatos:
		var blanco := enemigos[(candidato >> 1) & 0xFFFF]
		if candidato & 1 or _a_tiro(unidad, blanco):
			return blanco.id
	var volando := _volador_a_tiro(unidad)
	if volando:
		return volando.id
	for edificio in _sim.edificios:
		# Un fortín vacío sirve más entero.
		if edificio.bando != unidad.bando and edificio.vida > 0.0 and not Fortines.esta_vacio(edificio) \
				and not _sim.zonas.a_salvo(edificio) and _pared_a_tiro(unidad, edificio):
			return edificio.id
	return 0


## El que le ordenaron o, si no, donde haya más enemigos juntos entre los que su
## bando está viendo. Los edificios, solo si alguien los tiene enfrente.
func _elegir_blanco_lejano(unidad: Unidad, enemigos: Array[Unidad]) -> int:
	if unidad.camina() or (unidad.tarea and unidad.tarea.tipo == Orden.Tipo.BOMBARDEAR):
		return 0
	var ordenado := unidad.tarea.objetivo if unidad.tarea else 0
	var pared := _sim.construccion(ordenado)
	if pared and _pared_a_tiro(unidad, pared):
		return ordenado
	var blanco := _sim.unidad(ordenado)
	if blanco and _sim.es_visible(blanco) and _a_tiro(unidad, blanco):
		return ordenado
	# Mientras recarga conserva el suyo: no hace falta volver a buscar.
	blanco = _sim.unidad(unidad.objetivo)
	if blanco and _sim.tick + TICKS_ENTRE_MIRADAS < unidad.listo_en \
			and _sim.es_visible(blanco) and _a_tiro(unidad, blanco):
		return blanco.id
	var a_la_vista: Array[Unidad] = []
	for otra in enemigos:
		if _sim.es_visible(otra):
			a_la_vista.append(otra)
	var mejor := 0
	var vale := unidad.datos.arma.vale_la_pena
	var radio := abarca(unidad.datos.arma)
	for otra in a_la_vista:
		if not _a_tiro(unidad, otra):
			continue
		var suma := 0.0
		for vecina in a_la_vista:
			if vecina.posicion.distance_squared_to(otra.posicion) <= radio * radio:
				suma += vecina.datos.costo * (unidad.datos.arma.contra_vehiculos if vecina.datos.blindado else 1.0)
		if otra.camina():
			suma *= VALE_EN_MARCHA
		if suma > vale:
			vale = suma
			mejor = otra.id
	if mejor:
		return mejor
	for edificio in _sim.edificios:
		if edificio.bando != unidad.bando and edificio.vida > 0.0 and edificio.descubierto \
				and not _sim.zonas.a_salvo(edificio) and _pared_a_tiro(unidad, edificio) and _observado(unidad.bando, edificio.fachada(unidad.posicion)):
			return edificio.id
	return 0


## Si alguien de ese bando, o un dron suyo, tiene ese punto a la vista.
func _observado(bando: int, punto: Vector2) -> bool:
	return _sim.drones.any(func(d: Dron) -> bool:
			return d.bando == bando and d.posicion.distance_to(punto) <= d.datos.vision) \
		or _sim.unidades.any(func(u: Unidad) -> bool:
			return u.bando == bando and u.posicion.distance_to(punto) <= u.vision() \
				and _sim.mapa.vista_libre(u.posicion, punto))


## Metros desde los que se le descubre mientras está escondida. 0 si no sabe esconderse.
static func sigilo_de(unidad: Unidad) -> float:
	return maxf(unidad.datos.sigilo, Guarnicion.SIGILO) if unidad.dentro and not unidad.en_azotea and unidad.datos.sigilo == 0.0 \
		else unidad.datos.sigilo


## Quieta y callada, si es de las que saben esconderse o está dentro de una casa.
static func escondida(sim: Simulacion, unidad: Unidad) -> bool:
	return (unidad.datos.sigilo > 0.0 or (unidad.dentro != 0 and not unidad.en_azotea)) and not unidad.camina() \
		and sim.tick >= unidad.disparo_en + TICKS_PARA_ESCONDERSE


static func alcance_aereo(unidad: Unidad) -> float:
	var suyo := unidad.datos.arma.alcance_aereo
	return suyo if suyo > 0.0 else minf(ALCANCE_A_DRON, unidad.alcance())


## Lo enemigo que vuela más cerca y a lo que le puede tirar, o null. Va por encima de
## todo: ninguna casa lo tapa.
func _volador_a_tiro(unidad: Unidad) -> Volador:
	if not unidad.datos.arma.contra_drones or (_sim.drones.is_empty() and _sim.aviacion.naves.is_empty()):
		return null
	var mejor: Volador = null
	var cerca := alcance_aereo(unidad)
	for nave in _sim.aviacion.naves:
		var lejos := nave.posicion.distance_to(unidad.posicion)
		if nave.bando != unidad.bando and nave.vida > 0.0 and lejos <= cerca:
			mejor = nave
			cerca = lejos
	if mejor:
		return mejor
	for dron in _sim.drones:
		var lejos := dron.posicion.distance_to(unidad.posicion)
		if dron.bando != unidad.bando and dron.vida > 0.0 and lejos <= cerca:
			mejor = dron
			cerca = lejos
	return mejor


## Los cohetes son para los vehículos y las balas, para lo que no tiene blindaje.
static func prefiere(unidad: Unidad, blanco: Unidad) -> bool:
	if unidad.datos.arma.radio_explosion > 0.0:
		# Un cañón sirve contra todo.
		return true
	if unidad.datos.arma.contra_vehiculos > 1.0:
		# Y para las casas: a quien se mete en una, los cohetes se la tiran encima.
		return blanco.datos.es_vehiculo or blanco.dentro != 0
	return not blanco.datos.blindado


## Parado, un vehículo pone el frente hacia quien le dispara.
func _encarar(vehiculo: Unidad) -> void:
	var punto := _sim.mira_de(vehiculo)
	if punto != Vector2.INF:
		Movimiento.girar(vehiculo, vehiculo.posicion.direction_to(punto))


## Un vehículo al que le ordenaron cuidar un lado no da la vuelta aunque le tiren por otro.
func _mirar_al_frente(unidad: Unidad) -> void:
	if unidad.datos.es_vehiculo:
		Movimiento.girar(unidad, unidad.frente)
	elif unidad.objetivo == 0:
		unidad.mirando = unidad.frente


## Si un tiro desde ahí le da en la espalda.
static func por_detras(vehiculo: Unidad, tirador: Vector2) -> bool:
	return vehiculo.posicion.direction_to(tirador).dot(vehiculo.mirando) < POR_DETRAS


## Por cuánto se multiplica el daño de un tiro según el lado por donde entra.
static func blindaje(vehiculo: Unidad, tirador: Vector2) -> float:
	if por_detras(vehiculo, tirador):
		return vehiculo.datos.dano_por_detras
	return vehiculo.datos.dano_de_frente \
		if vehiculo.posicion.direction_to(tirador).dot(vehiculo.mirando) >= DE_FRENTE else 1.0


## Lo que un arma le hace a un vehículo o a un soldado, sin contar por dónde le pega.
static func _efecto(contra_vehiculos: float, contra_gente: float, blanco: Unidad) -> float:
	if not blanco.datos.es_vehiculo:
		return contra_gente
	return contra_vehiculos if blanco.datos.blindado else maxf(contra_vehiculos, 1.0)


## Lo que su proyectil hace al estallar, en datos sueltos para que se pueda guardar.
static func _explosion(arma: DatosArma, desde: Vector2) -> Dictionary:
	return {} if arma.radio_explosion == 0.0 else {radio = arma.radio_explosion, dano = arma.dano,
		contra_vehiculos = arma.contra_vehiculos, contra_gente = arma.contra_gente, contra_casas = arma.contra_casas,
		contra_edificios = arma.contra_edificios, de_arriba = arma.indirecta,
		desde = desde}


## Daño de un acierto de esa unidad a ese blanco, tal como están ahora.
func dano_a(unidad: Unidad, blanco: Unidad) -> float:
	var arma := unidad.datos.arma
	return arma.dano * _efecto(arma.contra_vehiculos, arma.contra_gente, blanco) \
		* (blindaje(blanco, unidad.posicion) if blanco.datos.es_vehiculo else 1.0)


## Si debe detenerse a disparar, seguir caminando o ir tras su objetivo.
func _decidir(unidad: Unidad) -> void:
	unidad.plantada = false
	if unidad.tarea == null:
		return
	match unidad.tarea.tipo:
		Orden.Tipo.AVANZAR:
			if not unidad.tarea.desviada:
				unidad.plantada = _tiene_que_parar(unidad)
			elif not unidad.se_mueve() and not _tiene_que_parar(unidad):
				_sim.retomar_ruta(unidad)
		Orden.Tipo.ATACAR:
			if unidad.tarea.objetivo < 0:
				_asediar(unidad)
			else:
				_perseguir(unidad)
		Orden.Tipo.BOMBARDEAR:
			_ponerse_a_distancia(unidad)
		Orden.Tipo.SUPRIMIR:
			_ponerse_a_barrer(unidad)


## Va hasta donde vea y alcance el lugar que le ordenaron barrer.
func _ponerse_a_barrer(unidad: Unidad) -> void:
	if puede_barrer(_sim, unidad, unidad.tarea.destino):
		if unidad.se_mueve():
			_sim.movimiento.detener(unidad)
	elif not unidad.se_mueve():
		if unidad.tarea.buscando:
			# Ya lo intentó: no hay desde dónde.
			_sim.terminar_tarea(unidad)
			return
		unidad.tarea.buscando = true
		_sim.acercar(unidad, unidad.tarea.destino)


## Va hasta donde alcance el punto que le ordenaron bombardear.
func _ponerse_a_distancia(unidad: Unidad) -> void:
	var tarea := unidad.tarea
	if a_distancia(unidad, unidad.posicion, tarea.destino):
		if unidad.se_mueve():
			_sim.movimiento.detener(unidad)
	elif unidad.posicion.distance_to(tarea.destino) < unidad.datos.arma.alcance_minimo:
		_sim.terminar_tarea(unidad)
	elif not unidad.se_mueve():
		if tarea.buscando:
			# Ya lo intentó: no hay por dónde acercarse más.
			_sim.terminar_tarea(unidad)
			return
		tarea.buscando = true
		_sim.acercar(unidad, tarea.destino)


## Quien avanza se detiene si tiene a quién tirarle. El médico y el operador, además, cuando
## pelean sus compañeros o tiene un herido entre manos: no se adelanta al grupo.
func _tiene_que_parar(unidad: Unidad) -> bool:
	# Quien patrulla no se queda sitiando un edificio que tenga a tiro, ni quien va más lejos.
	if unidad.objetivo < 0 and unidad.atiende == 0 and (unidad.patrulla or _solo_de_paso(unidad)):
		return false
	# A lo que vuela se le tira sin detener el avance.
	return (unidad.objetivo != 0 and _sim.volador(unidad.objetivo) == null) or unidad.atiende != 0 \
		or ((unidad.datos.sana or unidad.datos.dron or unidad.datos.arma.indirecta) and Sanidad.pelean_a_su_lado(_sim, unidad))


## Si le está tirando a un edificio que no contesta y que no es al que lo mandaron.
func _solo_de_paso(unidad: Unidad) -> bool:
	var edificio := _sim.edificio(unidad.objetivo)
	return edificio != null and not edificio.dispara() \
		and edificio.fachada(unidad.tarea.destino).distance_to(unidad.tarea.destino) > A_SUS_PUERTAS


## Se acerca al edificio o casa hasta tenerlo a tiro y se queda disparándole.
func _asediar(unidad: Unidad) -> void:
	var pared := _sim.construccion(unidad.tarea.objetivo)
	if pared == null:
		_sim.terminar_tarea(unidad)
	elif unidad.tarea.desviada and unidad.se_mueve():
		return
	elif unidad.objetivo == pared.id:
		if unidad.se_mueve():
			_sim.movimiento.detener(unidad)
	elif unidad.posicion.distance_to(pared.centro()) < unidad.datos.arma.alcance_minimo:
		# Desde tan cerca no puede tirarle.
		_sim.terminar_tarea(unidad)
	elif not unidad.se_mueve():
		_sim.acercar(unidad, pared.fachada(unidad.posicion))


func _perseguir(unidad: Unidad) -> void:
	var tarea := unidad.tarea
	var blanco := _sim.unidad(tarea.objetivo)
	if blanco == null:
		_sim.terminar_tarea(unidad)
	elif _sim.es_visible(blanco):
		tarea.destino = blanco.posicion
		tarea.buscando = false
		if tarea.desviada and unidad.se_mueve():
			# Va hacia una cobertura cercana desde la que podrá seguir disparando.
			return
		if unidad.objetivo == blanco.id \
				or (unidad.datos.arma.indirecta and unidad.posicion.distance_to(blanco.posicion) <= unidad.alcance()):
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
	if arma.indirecta:
		_disparar_curvo(unidad)
		return
	if unidad.objetivo < 0:
		_disparar_a_pared(unidad)
		return
	if unidad.dentro:
		_sim.guarnicion.asomarse(_sim, unidad, unidad.objetivo)
		if _sim.tick < unidad.listo_en:
			return
	var volando := _sim.volador(unidad.objetivo)
	if volando:
		_disparar_arriba(unidad, volando)
		return
	var blanco := _sim.unidad(unidad.objetivo)
	# Pudo morir o esconderse desde la última mirada.
	if blanco == null or blanco.vida <= 0.0 or not _sim.es_visible(blanco) or not _a_tiro(unidad, blanco):
		unidad.objetivo = 0
		return
	_gastar_disparo(unidad)
	unidad.insiste_en = blanco.posicion
	var distancia := unidad.posicion.distance_to(blanco.posicion)
	var proteccion := cubierta_contra(blanco, unidad.posicion)
	if blanco.datos.es_vehiculo:
		if por_detras(blanco, unidad.posicion):
			blanco.flanqueada_hasta = _sim.tick + TICKS_AVISO_FLANCO
	elif proteccion == 0.0 and not blanco.camina() \
			and _sim.mapa.mejor_cobertura(Vector2i(blanco.posicion.floor())):
		blanco.flanqueada_hasta = _sim.tick + TICKS_AVISO_FLANCO
	var tirada := _azar.randf()
	var habria_acertado := probabilidad(unidad, distancia)
	if blanco.datos.es_vehiculo:
		habria_acertado = minf(habria_acertado * PUNTERIA_A_VEHICULO, 1.0)
	var acierta := tirada < habria_acertado * (1.0 - proteccion)
	var hasta := blanco.posicion
	if not acierta:
		if tirada < habria_acertado:
			# La bala que lo salva pega en su cobertura.
			hasta += (unidad.posicion - blanco.posicion).normalized() * (0.1 if blanco.dentro else 0.6)
		else:
			hasta += Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(0.4, DESVIO)
	var impacto := {objetivo = blanco.id, dano = dano_a(unidad, blanco), acierta = acierta, hasta = hasta,
		# De un vehículo saltan chispas, no sangre.
		en_cobertura = tirada < habria_acertado and (not acierta or blanco.datos.es_vehiculo),
		autor = unidad.id, bando = unidad.bando, supresion = arma.supresion,
		# Le dé o no a quien está dentro, la casa recibe el golpe.
		pared = blanco.dentro if tirada < habria_acertado else 0,
		dano_casa = arma.dano * arma.contra_casas, explosion = _explosion(unidad.datos.arma, unidad.posicion),
		proyectil = arma.velocidad_proyectil > 0.0}
	_lanzar(unidad, impacto, distancia)


## Una pared no se cubre ni esquiva: solo cuenta la puntería. Una casa es tan
## grande y está tan a la mano que no se falla.
func _disparar_a_pared(unidad: Unidad) -> void:
	var pared := _sim.construccion(unidad.objetivo)
	if pared == null or not _pared_a_tiro(unidad, pared):
		unidad.objetivo = 0
		return
	_gastar_disparo(unidad)
	var arma := unidad.datos.arma
	var hasta := pared.fachada(unidad.posicion)
	var distancia := unidad.posicion.distance_to(hasta)
	var acierta := _azar.randf() < probabilidad(unidad, distancia) or pared is not Edificio
	hasta += Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(0.0, DESVIO)
	var dano_casa := arma.dano * arma.contra_casas
	var fortin := (pared as Edificio).datos if Fortines.es_fortin(pared as Edificio) else null
	# Dé donde dé, lo que salta es pared y no sangre: se dibuja como cobertura.
	_lanzar(unidad, {objetivo = pared.id,
		dano = dano_casa if pared is not Edificio else arma.dano * arma.contra_edificios * (fortin.obra_a_balas \
			if arma.velocidad_proyectil == 0.0 and fortin else 1.0),
		gente = 0.0 if fortin == null else arma.dano * (fortin.de_cohete if arma.velocidad_proyectil > 0.0 else fortin.de_bala),
		dano_casa = dano_casa, explosion = _explosion(unidad.datos.arma, unidad.posicion), acierta = acierta, hasta = hasta, en_cobertura = true,
		autor = unidad.id, bando = unidad.bando, supresion = arma.supresion,
		proyectil = arma.velocidad_proyectil > 0.0}, distancia)


## Tira a donde está ahora su blanco. Si se mueve, cuando caiga ya no estará ahí.
func _disparar_curvo(unidad: Unidad) -> void:
	if en_salva(unidad, _sim.tick):
		_tirar_a(unidad, unidad.insiste_en, _observado(unidad.bando, unidad.insiste_en))
		return
	var blanco := _sim.unidad(unidad.objetivo)
	var pared := _sim.construccion(unidad.objetivo)
	if not (blanco and blanco.vida > 0.0 and _sim.es_visible(blanco) and _a_tiro(unidad, blanco)) \
			and not (pared and _pared_a_tiro(unidad, pared)):
		unidad.objetivo = 0
		return
	var punto := blanco.posicion if blanco else pared.centro()
	unidad.insiste_en = punto
	_tirar_a(unidad, punto, blanco != null or _observado(unidad.bando, pared.fachada(unidad.posicion)))


func _bombardear(unidad: Unidad) -> void:
	_tirar_a(unidad, unidad.tarea.destino, _observado(unidad.bando, unidad.tarea.destino))
	unidad.tarea.objetivo += 1
	# Los cohetes, todos los que le queden; los demás, unos cuantos tiros.
	if unidad.disparos_restantes == 0 if unidad.datos.arma.disparos_por_rafaga > 1 else unidad.tarea.objetivo >= SALVA:
		_sim.terminar_tarea(unidad)


## Una bala más al lugar que barre. No busca darle a nadie: a quien le pase cerca no lo
## deja asomarse, y al que esté justo ahí puede tocarle.
func _barrer(unidad: Unidad) -> void:
	var por_orden := barre(unidad)
	var lugar := unidad.tarea.destino if por_orden else unidad.insiste_en
	if not puede_barrer(_sim, unidad, lugar):
		unidad.insiste_hasta = 0
		return
	if unidad.dentro:
		_sim.guarnicion.pasar_a(_sim, unidad, _sim.guarnicion.ventana_hacia(_sim, unidad, lugar))
		if _sim.tick < unidad.listo_en:
			return
	_gastar_disparo(unidad, SOSTENIDO)
	var arma := unidad.datos.arma
	var abre := Vector2.from_angle(_azar.randf() * TAU) * sqrt(_azar.randf()) * arma.barrido * (1.0 if por_orden else 0.5)
	var hasta := lugar + abre
	if not _sim.mapa.vista_libre(unidad.posicion, hasta):
		# Algo tapa esa parte: pega más al centro, que sí se ve.
		hasta = lugar + abre * 0.25
	var tocado: Unidad = null
	var cerca := ROCE
	for otra: Unidad in _enemigos[unidad.bando]:
		var lejos := otra.posicion.distance_to(hasta) - (otra.datos.radio if otra.datos.es_vehiculo else 0.0)
		if otra.vida > 0.0 and lejos <= cerca:
			cerca = lejos
			tocado = otra
	var acierta := tocado != null and _azar.randf() >= cubierta_contra(tocado, unidad.posicion)
	var tiro := {objetivo = tocado.id if tocado else 0, dano = dano_a(unidad, tocado) if tocado else 0.0,
		acierta = acierta, hasta = hasta, en_cobertura = tocado != null and (not acierta or tocado.datos.es_vehiculo),
		autor = unidad.id, bando = unidad.bando, supresion = arma.supresion, proyectil = false}
	if por_orden:
		tiro.susto = arma.barrido
	_lanzar(unidad, tiro, unidad.posicion.distance_to(hasta))
	if por_orden:
		unidad.tarea.objetivo += 1
		if unidad.tarea.objetivo >= RAFAGAS * arma.disparos_por_rafaga:
			_sim.terminar_tarea(unidad)


func _tirar_a(unidad: Unidad, punto: Vector2, observado: bool) -> void:
	_gastar_disparo(unidad)
	var arma := unidad.datos.arma
	var distancia := unidad.posicion.distance_to(punto)
	var desvio := arma.dispersion * lerpf(DESVIO_CERCANO, 1.0, distancia / arma.alcance) \
		* (1.0 + unidad.supresion) / Escalafon.punteria(unidad)
	if not observado:
		desvio *= A_CIEGAS
	# Con la raíz, los tiros se reparten parejo por todo el círculo.
	var hasta := punto + Vector2.from_angle(_azar.randf() * TAU) * sqrt(_azar.randf()) * desvio
	var evento := _lanzar(unidad, {objetivo = 0, dano = 0.0, dano_casa = arma.dano * arma.contra_casas, acierta = false,
		hasta = hasta, en_cobertura = false, autor = unidad.id, bando = unidad.bando,
		supresion = arma.supresion, explosion = _explosion(unidad.datos.arma, unidad.posicion), proyectil = true}, distancia)
	if arma.disparos_por_rafaga > 1:
		# De una salva se avisa el área completa, no cada cohete.
		evento.area = desvio
		evento.centro = punto


func _disparar_arriba(unidad: Unidad, blanco: Volador) -> void:
	var distancia := unidad.posicion.distance_to(blanco.posicion)
	if blanco.vida <= 0.0 or distancia > alcance_aereo(unidad):
		unidad.objetivo = 0
		return
	_gastar_disparo(unidad)
	var hasta := blanco.posicion
	var arma := unidad.datos.arma
	var nave := blanco as Aeronave
	var especial := arma.alcance_aereo > 0.0
	var atina := PUNTERIA_A_DRON
	if especial:
		# La distancia ya no pesa: su alcance hacia arriba es mayor que el del suelo.
		atina = PUNTERIA_AEREA if nave else PUNTERIA_AEREA_A_DRON
		distancia *= unidad.alcance() / arma.alcance_aereo
	elif nave:
		# Es grande: cuesta menos darle, pero le hace poco.
		atina = 1.0
	if _azar.randf() < probabilidad(unidad, distancia) * atina:
		var dano := arma.dano * (nave.datos.de_bala if nave and not especial else 1.0)
		var entera: float = nave.datos.vida if nave else (blanco as Dron).datos.vida
		Escalafon.premiar(_sim, unidad, Escalafon.POR_DRON * minf(dano, blanco.vida) / entera)
		blanco.vida -= dano
	else:
		hasta += Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(0.4, DESVIO)
	_sim.anotar({tipo = Simulacion.Evento.DISPARO, id = unidad.id, desde = unidad.posicion,
		hasta = hasta, blanco = blanco.id, velocidad = 0.0})


## "descanso" es la parte que dura su pausa entre ráfagas.
func _gastar_disparo(unidad: Unidad, descanso := 1.0) -> void:
	unidad.disparo_en = _sim.tick
	if unidad.datos.sigilo > 0.0 or unidad.dentro or unidad.datos.arma.indirecta:
		unidad.visto_hasta = maxi(unidad.visto_hasta, _sim.tick + TICKS_DELATADO)
	var arma := unidad.datos.arma
	if unidad.disparos_restantes <= 0:
		unidad.disparos_restantes = arma.disparos_por_rafaga
	unidad.disparos_restantes -= 1
	var espera := arma.intervalo if unidad.disparos_restantes > 0 \
		else arma.pausa * Escalafon.pausa(unidad) * descanso \
			* (SIN_ASOMARSE if _sim.tick < unidad.barrida_hasta and unidad.esta_suprimida() else 1.0)
	unidad.listo_en = _sim.tick + maxi(roundi(espera * Simulacion.TICKS_POR_SEGUNDO), 1)


## Una granada de mano: ya trae cuándo llega.
func lanzar_a_mano(impacto: Dictionary) -> void:
	_en_vuelo.append(impacto)


## Las granadas de mano, también las de humo, que siguen en el aire.
func en_vuelo_a_mano() -> Array[Dictionary]:
	return _en_vuelo.filter(func(i: Dictionary) -> bool: return i.has("radio_humo"))


## La bala llega al instante; el proyectil, cuando recorra la distancia.
func _lanzar(unidad: Unidad, impacto: Dictionary, distancia: float) -> Dictionary:
	var arma := unidad.datos.arma
	var evento := {tipo = Simulacion.Evento.DISPARO, id = unidad.id, desde = unidad.posicion,
		hasta = impacto.hasta, blanco = impacto.objetivo, velocidad = arma.velocidad_proyectil}
	_sim.anotar(evento)
	if arma.velocidad_proyectil > 0.0:
		impacto.llega = _sim.tick + ceili((distancia / arma.velocidad_proyectil
			+ (SUBIDA if arma.indirecta else 0.0)) * Simulacion.TICKS_POR_SEGUNDO)
		if arma.indirecta:
			# Para que la vista enseñe dónde va a caer y cuándo.
			evento.llega = impacto.llega
			evento.radio = arma.radio_explosion
		_en_vuelo.append(impacto)
	else:
		_impactar(impacto)
	return evento


## Probabilidad de acertar a esa distancia, tal como está la unidad ahora.
func probabilidad(unidad: Unidad, distancia: float) -> float:
	var arma := unidad.datos.arma
	var resultado := arma.precision * Escalafon.punteria(unidad) * (1.0 - PERDIDA_POR_DISTANCIA * distancia / unidad.alcance())
	resultado *= 1.0 - PERDIDA_POR_SUPRESION * unidad.supresion
	return resultado * PUNTERIA_EN_MARCHA if unidad.camina() else resultado


## Lo que la cobertura protege a una unidad de ese tirador. Caminando no se cubre.
func cubierta_contra(unidad: Unidad, tirador: Vector2) -> float:
	if unidad.dentro:
		return Guarnicion.proteccion(_sim, unidad, tirador)
	if Repliegue.va(unidad) and unidad.camina() and not unidad.datos.es_vehiculo:
		return Repliegue.ESQUIVA
	return 0.0 if unidad.camina() or unidad.datos.es_vehiculo else _sim.mapa.proteccion(unidad.posicion, tirador)


func _resolver_vuelos() -> void:
	var siguen: Array[Dictionary] = []
	for impacto in _en_vuelo:
		if impacto.llega <= _sim.tick:
			_impactar(impacto)
		else:
			siguen.append(impacto)
	_en_vuelo = siguen


func _impactar(impacto: Dictionary) -> void:
	if impacto.get("humo", 0.0) > 0.0:
		_sim.granadas.soltar(_sim, impacto.hasta, impacto.radio_humo, impacto.humo)
		return
	# Vacía si solo daña a quien le pega. Las partidas viejas no la traen.
	var explosion: Dictionary = impacto.get("explosion", {})
	var radio: float = explosion.get("radio", 0.0)
	var susto := maxf(impacto.get("susto", RADIO_SUPRESION), radio * SUSTO)
	_sim.anotar({tipo = Simulacion.Evento.IMPACTO, lugar = impacto.hasta,
		acierta = impacto.acierta, proyectil = impacto.proyectil,
		en_cobertura = impacto.en_cobertura, radio = radio})
	# Asusta a todos los enemigos del tirador que estén cerca, le dé a alguien o no.
	for unidad: Unidad in _enemigos[impacto.bando]:
		if unidad.posicion.distance_squared_to(impacto.hasta) <= susto * susto:
			if impacto.proyectil or not unidad.datos.es_vehiculo:
				unidad.supresion = minf(unidad.supresion + impacto.supresion, 1.0)
			unidad.bajo_fuego_en = _sim.tick
			if impacto.has("susto"):
				unidad.barrida_hasta = _sim.tick + TICKS_BARRIDA
	if impacto.proyectil:
		_sim.ingenieria.golpear(_sim, impacto.hasta, impacto.get("dano_casa", 0.0),
			maxf(radio / 2.0, Ingenieria.RADIO_DE_GOLPE))
		var tirador := _sim.unidad(impacto.get("autor", 0))
		_sim.destrozos.golpear(_sim, impacto.hasta, impacto.get("dano_casa", 0.0), radio / 2.0,
			tirador.posicion if tirador else impacto.hasta)
	if impacto.acierta:
		var blanco := _sim.unidad(impacto.objetivo)
		# Quien disparó ya pudo caer, y las partidas viejas no traen este dato.
		var autor := _sim.unidad(impacto.get("autor", 0))
		if blanco:
			if autor:
				Escalafon.premiar_dano(_sim, autor, blanco, impacto.dano * blanco.refuerzo)
			blanco.vida -= impacto.dano * blanco.refuerzo
			blanco.sin_remedio = impacto.proyectil and blanco.vida <= 0.0
			Cortinas.revisar(_sim, blanco, autor.posicion if autor else impacto.get("desde", blanco.posicion),
				impacto.dano * blanco.refuerzo)
		if autor:
			Escalafon.premiar_asedio(_sim, autor, _sim.edificio(impacto.objetivo), impacto.dano)
		_danar(_sim.construccion(impacto.objetivo), impacto.dano)
		_sim.fortines.herir(_sim, _sim.edificio(impacto.objetivo), impacto.get("gente", 0.0))
	# Las partidas viejas no traen la pared.
	if impacto.get("pared", 0):
		_danar(_sim.construccion(impacto.pared), impacto.dano_casa)
	elif not impacto.acierta and impacto.proyectil and not explosion.get("de_arriba", false):
		# El cohete perdido estalla donde cae. Las partidas viejas no traen este dato.
		_danar(_sim.casa_en(impacto.hasta), impacto.get("dano_casa", 0.0))
		_danar(_sim.puente_en(impacto.hasta), impacto.get("dano_casa", 0.0) * Puente.PARTE_PERDIDA)
	if radio > 0.0:
		_estallar(impacto, explosion)


## Lo que un proyectil explosivo hace a los que están alrededor. Al que le pegó de
## lleno ya se le restó. Como con drones y minas, solo daña al rival.
func _estallar(impacto: Dictionary, explosion: Dictionary) -> void:
	var hasta: Vector2 = impacto.hasta
	var autor := _sim.unidad(impacto.autor)
	# Una granada que entró por la ventana: alcanza a todos los de adentro y a nadie de afuera.
	var casa_tomada := _sim.casa(explosion.get("dentro", 0))
	if casa_tomada and casa_tomada.vida <= 0.0:
		casa_tomada = null
	for unidad: Unidad in _enemigos[impacto.bando]:
		var lejos := unidad.posicion.distance_to(hasta)
		if casa_tomada:
			lejos = minf(lejos, explosion.radio / 2.0) if unidad.dentro == casa_tomada.id else INF
		if unidad.datos.es_vehiculo:
			lejos = maxf(lejos - unidad.datos.radio, 0.0)
		if unidad.vida <= 0.0 or lejos > explosion.radio \
				or (impacto.acierta and unidad.id == impacto.objetivo):
			continue
		var dano: float = explosion.dano * _efecto(explosion.contra_vehiculos, explosion.get("contra_gente", 1.0), unidad) * _merma(lejos, explosion)
		if not unidad.datos.es_vehiculo:
			if not explosion.de_arriba:
				# Vuela raso: los costales paran las esquirlas aunque caiga justo encima de ellos.
				dano *= 1.0 - maxf(cubierta_contra(unidad, hasta), cubierta_contra(unidad, explosion.desde))
			elif unidad.dentro and not unidad.en_azotea:
				dano *= 1.0 if casa_tomada else Guarnicion.BAJO_TECHO
			elif _sim.mapa.es_zanja(Vector2i(unidad.posicion.floor())):
				dano *= _sim.ingenieria.en_zanja(Vector2i(unidad.posicion.floor()))
		dano *= unidad.refuerzo
		if autor:
			Escalafon.premiar_dano(_sim, autor, unidad, dano)
		unidad.vida -= dano
		unidad.sin_remedio = unidad.vida <= 0.0
		Cortinas.revisar(_sim, unidad, autor.posicion if autor else explosion.desde, dano)
	if not explosion.de_arriba:
		return
	for casa in _sim.casas:
		_danar_cerca(casa, hasta, explosion, explosion.contra_casas)
	for puente in _sim.puentes:
		_danar_cerca(puente, hasta, explosion, explosion.contra_casas)
	for edificio in _sim.edificios:
		if edificio.bando != impacto.bando and edificio.vida > 0.0:
			var dano := _danar_cerca(edificio, hasta, explosion, explosion.contra_edificios)
			var lejos := edificio.fachada(hasta).distance_to(hasta)
			if lejos <= explosion.radio:
				_sim.fortines.herir(_sim, edificio, explosion.dano * _merma(lejos, explosion)
					* (edificio.datos.de_granada if explosion.get("a_mano", false) else edificio.datos.de_explosion))
			if autor and dano > 0.0:
				Escalafon.premiar_asedio(_sim, autor, edificio, dano)


## La gente de un fortín descubre, elige al más cercano y le tira. No se mueve ni recibe
## órdenes. Cada baja alarga la pausa entre ráfagas.
func _atender_fortin(fortin: Edificio) -> void:
	var arma := fortin.arma()
	if (_sim.tick - fortin.id) % TICKS_ENTRE_MIRADAS == 0:
		fortin.objetivo = _mirar_desde_fortin(fortin)
	if fortin.objetivo == 0 or _sim.tick < fortin.listo_en:
		return
	var blanco := _sim.unidad(fortin.objetivo)
	var desde := fortin.fachada(blanco.posicion) if blanco else Vector2.ZERO
	if blanco == null or blanco.vida <= 0.0 or not _sim.es_visible(blanco) or not _sim.mapa.vista_libre(desde, blanco.posicion):
		fortin.objetivo = 0
		return
	if fortin.disparos_restantes <= 0:
		fortin.disparos_restantes = arma.disparos_por_rafaga
	fortin.disparos_restantes -= 1
	var espera := arma.intervalo if fortin.disparos_restantes > 0 \
		else arma.pausa * (float(fortin.datos.dotacion) / Fortines.gente(fortin) if Fortines.es_fortin(fortin) else 1.0)
	fortin.listo_en = _sim.tick + maxi(roundi(espera * Simulacion.TICKS_POR_SEGUNDO), 1)
	fortin.descubierto = true
	var distancia := desde.distance_to(blanco.posicion)
	var atina := arma.precision * (1.0 - PERDIDA_POR_DISTANCIA * distancia / arma.alcance)
	if blanco.datos.es_vehiculo:
		atina = minf(atina * PUNTERIA_A_VEHICULO, 1.0)
	var tirada := _azar.randf()
	var acierta := tirada < atina * (1.0 - cubierta_contra(blanco, desde))
	var hasta := blanco.posicion
	if not acierta:
		hasta += Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(0.4, DESVIO)
	_sim.anotar({tipo = Simulacion.Evento.DISPARO, id = fortin.id, desde = desde, hasta = hasta,
		blanco = blanco.id, velocidad = 0.0})
	_impactar({objetivo = blanco.id, dano = arma.dano * _efecto(arma.contra_vehiculos, arma.contra_gente, blanco) * (blindaje(blanco, desde) if blanco.datos.es_vehiculo else 1.0),
		acierta = acierta, hasta = hasta, en_cobertura = tirada < atina and (not acierta or blanco.datos.es_vehiculo),
		autor = 0, desde = desde, bando = fortin.bando, supresion = arma.supresion, proyectil = false})


## Lo que un edificio ve por su cuenta, y el mortero de un fortín.
func _vigilar(edificio: Edificio) -> void:
	var lejos := edificio.vision()
	if lejos > 0.0 and (_sim.tick - edificio.id) % TICKS_ENTRE_MIRADAS == 0:
		for otra: Unidad in _enemigos[edificio.bando]:
			var desde := edificio.fachada(otra.posicion)
			var distancia := desde.distance_to(otra.posicion)
			if distancia <= lejos and otra.visto_hasta < _sim.tick + TICKS_RECUERDO \
					and (distancia <= sigilo_de(otra) or not escondida(_sim, otra)) and _sim.mapa.vista_libre(desde, otra.posicion):
				otra.visto_hasta = _sim.tick + TICKS_RECUERDO
	var mortero := edificio.mortero()
	if mortero == null or edificio.gente <= 0.0 or _sim.tick < edificio.mortero_listo_en:
		return
	var centro := edificio.centro()
	var blanco: Unidad = null
	var cerca := mortero.alcance
	for otra: Unidad in _enemigos[edificio.bando]:
		var distancia := centro.distance_to(otra.posicion)
		if distancia >= mortero.alcance_minimo and distancia < cerca and otra.vida > 0.0 and not otra.camina() and _sim.es_visible(otra):
			cerca = distancia
			blanco = otra
	if blanco == null:
		return
	edificio.mortero_listo_en = _sim.tick + roundi(mortero.pausa * Simulacion.TICKS_POR_SEGUNDO)
	var hasta := blanco.posicion + Vector2.from_angle(_azar.randf() * TAU) * sqrt(_azar.randf()) * mortero.dispersion
	var llega := _sim.tick + ceili((cerca / mortero.velocidad_proyectil + SUBIDA) * Simulacion.TICKS_POR_SEGUNDO)
	_sim.anotar({tipo = Simulacion.Evento.DISPARO, id = edificio.id, desde = centro, hasta = hasta, blanco = 0,
		velocidad = mortero.velocidad_proyectil, llega = llega, radio = mortero.radio_explosion, bando = edificio.bando})
	_en_vuelo.append({objetivo = 0, dano = 0.0, dano_casa = mortero.dano * mortero.contra_casas, acierta = false,
		hasta = hasta, en_cobertura = false, autor = 0, bando = edificio.bando, supresion = mortero.supresion,
		explosion = _explosion(mortero, centro), proyectil = true, llega = llega})


func _mirar_desde_fortin(fortin: Edificio) -> int:
	var elegido := 0
	var alcance := fortin.arma().alcance
	var cerca := alcance
	for otra: Unidad in _enemigos[fortin.bando]:
		var desde := fortin.fachada(otra.posicion)
		var distancia := desde.distance_to(otra.posicion)
		if distancia > alcance \
				or (distancia > sigilo_de(otra) and escondida(_sim, otra) and not _sim.es_visible(otra)) \
				or not _sim.mapa.vista_libre(desde, otra.posicion):
			continue
		otra.visto_hasta = maxi(otra.visto_hasta, _sim.tick + TICKS_RECUERDO)
		if distancia < cerca:
			cerca = distancia
			elegido = otra.id
	return elegido


static func _merma(lejos: float, explosion: Dictionary) -> float:
	return 1.0 - PERDIDA_EN_LA_ORILLA * lejos / explosion.radio


## Devuelve el daño que le hizo.
## Tira a lo más cercano que se vea. Si no hay nadie, a un edificio.
func _atender_helicoptero(nave: Aeronave) -> void:
	var arma := nave.datos.arma
	if (_sim.tick + nave.id) % TICKS_ENTRE_MIRADAS == 0:
		nave.objetivo = _mirar_desde_arriba(nave)
	if nave.objetivo == 0 or _sim.tick < nave.listo_en:
		return
	var blanco := _sim.unidad(nave.objetivo)
	var pared := _sim.edificio(nave.objetivo)
	if (blanco == null or blanco.vida <= 0.0) and (pared == null or pared.vida <= 0.0):
		nave.objetivo = 0
		return
	if nave.disparos_restantes <= 0:
		nave.disparos_restantes = arma.disparos_por_rafaga
	nave.disparos_restantes -= 1
	nave.listo_en = _sim.tick + maxi(roundi((arma.intervalo if nave.disparos_restantes > 0 else arma.pausa) * Simulacion.TICKS_POR_SEGUNDO), 1)
	var punto := blanco.posicion if blanco else pared.fachada(nave.posicion)
	var atina := arma.precision * (1.0 - PERDIDA_POR_DISTANCIA * nave.posicion.distance_to(punto) / arma.alcance)
	var tirada := _azar.randf()
	var acierta := pared != null
	var dano := arma.dano
	if blanco:
		dano *= _efecto(arma.contra_vehiculos, arma.contra_gente, blanco)
		if blanco.datos.es_vehiculo:
			atina = minf(atina * PUNTERIA_A_VEHICULO, 1.0)
		elif blanco.dentro and not blanco.en_azotea:
			atina *= 1.0 - cubierta_contra(blanco, nave.posicion)
		elif _sim.mapa.es_zanja(Vector2i(blanco.posicion.floor())):
			# Desde arriba solo la zanja cubre algo.
			atina *= _sim.ingenieria.en_zanja(Vector2i(blanco.posicion.floor()))
		acierta = tirada < atina
	else:
		dano *= arma.contra_edificios
	var hasta := punto
	if not acierta:
		hasta += Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(0.4, DESVIO)
	_sim.anotar({tipo = Simulacion.Evento.DISPARO, id = nave.id, desde = nave.posicion, hasta = hasta,
		blanco = nave.objetivo, velocidad = 0.0})
	_impactar({objetivo = nave.objetivo, dano = dano, acierta = acierta, hasta = hasta, en_cobertura = false,
		autor = 0, bando = nave.bando, supresion = arma.supresion, proyectil = false,
		gente = dano if pared else 0.0})


func _mirar_desde_arriba(nave: Aeronave) -> int:
	var mejor := 0
	var cerca := nave.datos.arma.alcance
	for otra: Unidad in _enemigos[nave.bando]:
		var lejos := otra.posicion.distance_to(nave.posicion)
		# Primero quien puede derribarlo.
		if otra.datos.arma.alcance_aereo > 0.0:
			lejos *= 0.5
		if lejos <= cerca and otra.vida > 0.0 and _sim.es_visible(otra):
			mejor = otra.id
			cerca = lejos
	if mejor:
		return mejor
	for edificio in _sim.edificios:
		var lejos := edificio.fachada(nave.posicion).distance_to(nave.posicion)
		if edificio.bando != nave.bando and edificio.vida > 0.0 and edificio.descubierto \
				and not Fortines.esta_vacio(edificio) and lejos <= cerca:
			mejor = edificio.id
			cerca = lejos
	return mejor


## El fuego no llega por un proyectil: Aviacion lo pide fuera de avanzar().
func danar_desde_el_aire(simulacion: Simulacion, pared: Construccion, dano: float) -> void:
	_sim = simulacion
	_danar(pared, dano)
	_sim = null


func _danar_cerca(pared: Construccion, lugar: Vector2, explosion: Dictionary, efecto: float) -> float:
	var lejos := pared.fachada(lugar).distance_to(lugar)
	if pared.vida <= 0.0 or lejos > explosion.radio:
		return 0.0
	var dano: float = explosion.dano * efecto * _merma(lejos, explosion)
	_danar(pared, dano)
	return dano


## Con null no hace nada.
func _danar(pared: Construccion, dano: float) -> void:
	if pared == null or dano <= 0.0 or (pared is Puente and pared.caido):
		return
	var casa := pared as Casa
	if casa and casa.fortificada():
		dano *= Casa.DANO_FORTIFICADA
	elif pared is Edificio:
		dano *= (pared as Edificio).producto(&"dano_al_edificio")
	pared.vida = maxf(pared.vida - dano, 0.0)
	pared.atacado_en = _sim.tick
	if pared.vida == 0.0:
		var que := Simulacion.Evento.DERRUMBE
		if pared is Casa:
			que = Simulacion.Evento.DERRUMBE_CASA
		elif pared is Puente:
			que = Simulacion.Evento.DERRUMBE_PUENTE
		_sim.anotar({id = pared.id, tipo = que})
