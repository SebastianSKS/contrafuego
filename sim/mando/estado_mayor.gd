class_name EstadoMayor
extends RefCounted
## Lo que decide cada comandante con lo que tiene (DISENO.md, "Radio y comandantes").
##
## Cuenta cuánta fuerza hay enfrente, cuánta hay de este lado y cuánta ya va en camino, y manda
## solo la que falta: la más próxima que sirva, por donde menos la vean. Si ni con todo alcanza,
## no manda a nadie a morir: pide que se replieguen. No sabe nada que su bando no esté viendo.

const TICKS := Simulacion.TICKS_POR_SEGUNDO
## A quién no le alcanza la ayuda: llegaría después de tantos segundos.
const TARDE := 75.0
## Lo que alarga un camino real a la línea recta, para estimar rápido.
const RODEO := 1.25
## Con menos de esta parte de su vida, nadie sale a ayudar a otro.
const ENTEROS := 0.5
## Sin al menos esto de fuerza, no son tropa para mandar a pelear.
const CUENTA := 40.0
## Con menos de esta parte de lo que hay enfrente, contando la ayuda, no hay nada que hacer.
const IMPOSIBLE := 0.5
## Si contra lo que tienen enfrente les queda menos de esta parte, saca a los que mandó.
const ARROLLADOS := 0.35
## Para callar a uno solo que los tiene clavados basta un pelotón.
const UN_PELOTON := 90.0
const TICKS_ENTRE_EMPUJONES := 6 * TICKS
const TICKS_ENTRE_SALVAS := 14 * TICKS
const TICKS_ENTRE_RECLUTAS := 25 * TICKS
const TUBOS := 3
## Una batería que tarde más que esto en recargar no sirve para esa petición.
const TICKS_LISTOS := 12 * TICKS
## Metros de más que se respetan entre lo que se bombardea y la gente propia.
const MARGEN_PROPIO := 5.0
const JUNTOS := 4.0
## Metros que está dispuesta a acercarse la artillería para alcanzar.
const ACERCA := 60.0
## Distancia del Puesto a la que se espera una ofensiva, y lo que ocupa cada pelotón en la línea.
const DELANTE := 38.0
const FRENTE_DE_PELOTON := 12.0
## Encargo de quien está apostado esperando una ofensiva y de quien fue a que lo curen o lo
## reparen: siguen libres para lo que haga falta, y al final regresan.
const APOSTADO := -1
const CURANDOSE := -2
## Un helicóptero no va a donde se haya visto algo antiaéreo a menos de esto.
const CIELO_CERRADO := 65.0
## Metros detrás de los que piden donde caen los paracaidistas, y los que debe haber libres de enemigos.
const DETRAS := 14.0
const LEJOS_DEL_ENEMIGO := 18.0

const ATIENDE: Array[Array] = [
	[Peticion.Tipo.REFUERZO, Peticion.Tipo.BLINDADO, Peticion.Tipo.FUEGO, Peticion.Tipo.DEFENDER, Peticion.Tipo.MEDICO],
	[Peticion.Tipo.REFUERZO, Peticion.Tipo.BLINDADO, Peticion.Tipo.FUEGO, Peticion.Tipo.DEFENDER, Peticion.Tipo.AEREO, Peticion.Tipo.AVERIA],
	[Peticion.Tipo.REFUERZO, Peticion.Tipo.BLINDADO, Peticion.Tipo.FUEGO, Peticion.Tipo.DEFENDER],
]
## Qué tan urgente es cada tipo, en el orden de Peticion.Tipo.
const URGENCIA: Array[float] = [60.0, 70.0, 45.0, 80.0, 60.0, 40.0, 55.0]


static func avanzar(sim: Simulacion, mando: Mando, oficial: Oficial) -> void:
	var rama := oficial.datos.rama
	var turno := (sim.tick + rama * 3) % TICKS
	if turno % 10 == 0:
		var cual := _la_mas_urgente(sim, mando, oficial)
		if cual:
			cual.piensa_en[rama] = sim.tick + roundi(maxf(oficial.datos.respuesta, 1.0) * TICKS)
			match rama:
				DatosOficial.Rama.INFANTERIA:
					_infanteria(sim, mando, oficial, cual)
				DatosOficial.Rama.MECANIZADOS:
					_mecanizados(sim, mando, oficial, cual)
				DatosOficial.Rama.AIRE:
					_aire(sim, mando, oficial, cual)
	if turno == 5 and rama != DatosOficial.Rama.AIRE:
		for actual in mando.peticiones:
			if actual.bando == oficial.bando and actual.estado == Peticion.Estado.EN_CAMINO:
				_dirigir(sim, mando, oficial, actual)
		if (sim.tick / TICKS) % 5 == rama:
			_prevenir(sim, mando, oficial)


## De las que le tocan y ya puede pensar, la que menos puede esperar. O null.
static func _la_mas_urgente(sim: Simulacion, mando: Mando, oficial: Oficial) -> Peticion:
	var rama := oficial.datos.rama
	var mejor: Peticion = null
	var vale := -INF
	for actual in mando.peticiones:
		if actual.bando != oficial.bando or not actual.abierta() or actual.tipo not in ATIENDE[rama] or sim.tick < actual.piensa_en[rama]:
			continue
		if actual.estado == Peticion.Estado.PROPUESTA and actual.rama == rama and not actual.autorizada:
			continue
		var aprieta := URGENCIA[actual.tipo] + minf((sim.tick - actual.desde) / float(TICKS), 30.0) \
			+ 10.0 * minf(actual.gente / maxf(actual.propia.x, 1.0), 3.0)
		if _es_el_puesto(sim, actual):
			aprieta += 100.0
		if aprieta > vale:
			vale = aprieta
			mejor = actual
	return mejor


static func _es_el_puesto(sim: Simulacion, cual: Peticion) -> bool:
	var casa := sim.nucleo(cual.bando)
	return casa != null and casa.fachada(cual.lugar).distance_to(cual.lugar) < Mando.RADIO_PROPIO


static func _enemigos(sim: Simulacion, bando: int, lugar: Vector2, radio := Mando.RADIO_ENEMIGO) -> Array[Unidad]:
	return sim.unidades.filter(func(u: Unidad) -> bool:
		return u.bando != bando and sim.es_visible(u) and u.posicion.distance_to(lugar) <= radio)


## --- Contestar ---

## Si para esto le basta con lo que tiene permitido o el jugador ya dijo que sí.
static func _puede(oficial: Oficial, cual: Peticion, hace_falta: Oficial.Permiso) -> bool:
	return (cual.autorizada and cual.rama == oficial.datos.rama) or oficial.permiso >= hace_falta


static func _proponer(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion, motivo: StringName) -> void:
	if cual.estado in [Peticion.Estado.EN_CAMINO, Peticion.Estado.PROPUESTA]:
		# Ya va alguien o ya se le preguntó al jugador: una cosa a la vez.
		return
	cual.rama = oficial.datos.rama
	cual.motivo = motivo
	mando.cambiar(sim, cual, Peticion.Estado.PROPUESTA)
	mando._anotar(sim, cual, Mando.Clase.PROPONE)


## Él no puede. Solo cuenta como un no cuando tampoco puede ningún otro.
static func _negar(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion, motivo: StringName) -> void:
	var rama := oficial.datos.rama
	cual.nego_en[rama] = sim.tick
	cual.piensa_en[rama] = sim.tick + Mando.TICKS_INSISTE
	cual.autorizada = false
	if cual.estado == Peticion.Estado.EN_CAMINO:
		return
	for otra in 3:
		if otra != rama and mando.oficial(cual.bando, otra) and cual.tipo in ATIENDE[otra] and cual.nego_en[otra] == 0:
			return
	var nueva := cual.estado != Peticion.Estado.NEGADA or cual.motivo != motivo
	cual.rama = rama
	cual.motivo = motivo
	mando.cambiar(sim, cual, Peticion.Estado.NEGADA)
	if nueva:
		mando._anotar(sim, cual, Mando.Clase.NIEGA)


static func _van(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion, quienes: Array[Unidad], motivo: StringName) -> void:
	for unidad in quienes:
		if unidad.encargo <= 0:
			if unidad.encargo == 0:
				unidad.vuelve_a = unidad.destino_final()
			unidad.encargo = cual.id
		if not cual.enviados.has(unidad.id):
			cual.enviados.append(unidad.id)
	cual.rama = oficial.datos.rama
	oficial.atendidas += 1 - cual.contestaron[cual.rama]
	cual.contestaron[cual.rama] = 1
	cual.motivo = motivo
	cual.autorizada = false
	cual.vigente = sim.tick
	cual.nego_en = [0, 0, 0]
	mando.cambiar(sim, cual, Peticion.Estado.EN_CAMINO)
	mando._anotar(sim, cual, Mando.Clase.CONTESTA)


static func _mandar(sim: Simulacion, orden: Orden) -> void:
	orden.mando = true
	sim.ordenar(orden)


static func _ids(quienes: Array) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for unidad in quienes:
		ids.append(unidad.id)
	return ids


## --- Con quién cuenta ---

## Los pelotones, o vehículos, que puede mandar ahí, del que llega primero al que llega al
## último: {gente, fuerza, llega, suyo}. "suyo" es de la reserva; los demás los puso el jugador.
static func libres(sim: Simulacion, mando: Mando, oficial: Oficial, lugar: Vector2, tambien_puestos: bool) -> Array[Dictionary]:
	var grupos: Dictionary[int, Array] = {}
	for unidad in sim.unidades:
		if unidad.bando == oficial.bando and unidad.datos.es_vehiculo == (oficial.datos.rama == DatosOficial.Rama.MECANIZADOS) \
				and not Acarreo.es_camion(unidad.datos):
			grupos.get_or_add(Mando.numero_de(unidad), []).append(unidad)
	var salen: Array[Dictionary] = []
	for numero in grupos:
		var gente: Array[Unidad] = []
		gente.assign(grupos[numero])
		var suyo := gente.all(func(u: Unidad) -> bool: return u.de_reserva and u.encargo <= 0)
		if not suyo and not (tambien_puestos and _en_calma(sim, mando, gente)):
			continue
		var fuerza := Vector2.ZERO
		var vida := 0.0
		var paso := INF
		for unidad in gente:
			if not unidad.datos.arma.indirecta:
				fuerza += Mando.fuerza(unidad)
			vida += unidad.vida / unidad.datos.vida
			paso = minf(paso, unidad.datos.velocidad)
		var medio := Maniobra.centro_de(gente)
		if maxf(fuerza.x, fuerza.y) < CUENTA or vida / gente.size() < ENTEROS or medio.distance_to(lugar) <= Mando.RADIO_PROPIO \
				or gente.any(func(u: Unidad) -> bool: return Mando.le_tiran(sim, u) or u.sujeta or Repliegue.va(u)):
			continue
		salen.append({gente = gente, fuerza = fuerza, llega = medio.distance_to(lugar) * RODEO / paso, suyo = suyo})
	salen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		# Primero la reserva: para eso está.
		if a.suyo != b.suyo:
			return a.suyo
		return a.gente[0].id < b.gente[0].id if a.llega == b.llega else a.llega < b.llega)
	return salen


## Un pelotón que puso el jugador y que ahora no hace falta donde está.
static func _en_calma(sim: Simulacion, mando: Mando, gente: Array[Unidad]) -> bool:
	if gente.any(func(u: Unidad) -> bool: return u.tarea != null or u.mantener or u.patrulla or u.encargo or u.objetivo or u.dentro):
		return false
	var medio := Maniobra.centro_de(gente)
	return _enemigos(sim, gente[0].bando, medio, Mando.RADIO_ENEMIGO * 1.5).is_empty() \
		and not mando.peticiones.any(func(p: Peticion) -> bool: return p.abierta() and p.lugar.distance_to(medio) < Mando.RADIO_ENEMIGO)


## De esos, los que bastan. Deja "guarda" en casa si puede.
static func _los_que_bastan(opciones: Array[Dictionary], falta: Vector2, guarda: int) -> Array[Dictionary]:
	var elegidos: Array[Dictionary] = []
	var queda := falta
	# Contra un blindado van primero los que le hacen algo.
	for de_cohetes in ([true, false] if falta.y > 0.0 else [false]):
		for opcion in opciones:
			if opcion.llega > TARDE or elegidos.has(opcion):
				continue
			if elegidos and opciones.size() - elegidos.size() <= guarda:
				return elegidos
			if de_cohetes and opcion.fuerza.y <= 0.0:
				continue
			if (de_cohetes and queda.y <= 0.0) or (not de_cohetes and queda.x <= 0.0):
				break
			elegidos.append(opcion)
			queda -= opcion.fuerza
	return elegidos


## Si con la ayuda seguirían siendo carne de cañón.
static func _es_imposible(cual: Peticion, elegidos: Array[Dictionary], van: Vector2) -> bool:
	var suma := cual.propia + van
	for opcion in elegidos:
		suma += opcion.fuerza
	return suma.x < cual.gente * IMPOSIBLE or suma.y < cual.blindados * Mando.CONTRA_BLINDADO * IMPOSIBLE


static func _en_marcha(sim: Simulacion, mando: Mando, cual: Peticion) -> Vector2:
	var suma := Vector2.ZERO
	for unidad in mando.enviados(sim, cual):
		if unidad.posicion.distance_to(cual.lugar) > Mando.RADIO_PROPIO:
			suma += Mando.fuerza(unidad)
	return suma


## Manda a cada grupo por su lado. "motivo" es lo que se contesta por radio.
static func _despachar(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion, elegidos: Array[Dictionary], motivo: StringName) -> void:
	var blanco := cual.blanco if cual.blanco != Vector2.INF else cual.lugar
	var enemigos := _enemigos(sim, cual.bando, blanco).slice(0, 5)
	var usados: Array[float] = []
	var todos: Array[Unidad] = []
	for opcion in elegidos:
		var gente: Array[Unidad] = opcion.gente
		var plan: Variant = Maniobra.hacia(sim, gente, blanco, enemigos, cual.lugar, oficial.datos.flanquea, usados)
		var punto: Vector2 = plan.punto if plan else cual.lugar
		if plan:
			usados.append(plan.rumbo)
		_mandar(sim, Orden.avanzar(cual.bando, _ids(gente), punto))
		todos.append_array(gente)
	cual.empuja_en = sim.tick + TICKS_ENTRE_EMPUJONES * 2
	_van(sim, mando, oficial, cual, todos, motivo)


## --- Infantería ---

static func _infanteria(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	if cual.tipo == Peticion.Tipo.MEDICO:
		_mandar_medico(sim, mando, oficial, cual)
		return
	if cual.autorizada and cual.motivo == &"retirada":
		_retirar(sim, mando, oficial, cual)
		return
	_reforzar(sim, mando, oficial, cual, &"voy")


## Lo que hacen por igual el de infantería y el de mecanizados: juntar lo que falta y mandarlo.
static func _reforzar(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion, motivo: StringName) -> void:
	var falta := mando.falta(sim, cual, oficial.datos.ventaja)
	if cual.tipo == Peticion.Tipo.FUEGO and cual.enviados.is_empty():
		falta.x = maxf(falta.x, UN_PELOTON)
	if falta == Vector2.ZERO:
		return
	var con_todo := _puede(oficial, cual, Oficial.Permiso.TODO)
	var opciones := libres(sim, mando, oficial, cual.lugar, con_todo)
	var elegidos := _los_que_bastan(opciones, falta, 0 if _es_el_puesto(sim, cual) else oficial.datos.guarda)
	if _es_imposible(cual, elegidos, _en_marcha(sim, mando, cual)) and not _es_el_puesto(sim, cual):
		if oficial.datos.rama == DatosOficial.Rama.INFANTERIA and cual.escuadra:
			_pedir_retirada(sim, mando, oficial, cual)
		else:
			_negar(sim, mando, oficial, cual, &"perdido" if elegidos else _por_que_nadie(sim, oficial, cual, opciones))
		return
	if elegidos:
		if _puede(oficial, cual, Oficial.Permiso.RESERVA):
			_despachar(sim, mando, oficial, cual, elegidos, motivo)
		else:
			_proponer(sim, mando, oficial, cual, &"mandar")
		return
	if _reclutar(sim, mando, oficial, cual, falta):
		return
	if not con_todo and not _los_que_bastan(libres(sim, mando, oficial, cual.lugar, true), falta, 0).is_empty():
		_proponer(sim, mando, oficial, cual, &"mover")
		return
	_negar(sim, mando, oficial, cual, _por_que_nadie(sim, oficial, cual, opciones))


static func _por_que_nadie(sim: Simulacion, oficial: Oficial, cual: Peticion, opciones: Array[Dictionary]) -> StringName:
	if cual.blindados > 0.0 and cual.gente == 0.0 and not opciones.is_empty():
		return &"sin_cohetes"
	return &"lejos" if not opciones.is_empty() else &"sin_reserva"


## A los suyos los saca; a los que puso el jugador, solo si lo autoriza.
static func _pedir_retirada(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	var suyos := _de_quien_pide(sim, cual)
	if suyos.is_empty():
		_negar(sim, mando, oficial, cual, &"perdido")
	elif suyos.all(func(u: Unidad) -> bool: return u.de_reserva) and _puede(oficial, cual, Oficial.Permiso.RESERVA):
		_retirar(sim, mando, oficial, cual)
	else:
		_proponer(sim, mando, oficial, cual, &"retirada")


static func _de_quien_pide(sim: Simulacion, cual: Peticion) -> Array[Unidad]:
	return sim.unidades.filter(func(u: Unidad) -> bool:
		return u.bando == cual.bando and Mando.numero_de(u) == cual.escuadra and not Repliegue.va(u))


static func _retirar(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	var suyos := _de_quien_pide(sim, cual)
	if suyos.is_empty():
		_negar(sim, mando, oficial, cual, &"perdido")
		return
	_mandar(sim, Orden.replegar(cual.bando, _ids(suyos)))
	_van(sim, mando, oficial, cual, suyos, &"retirada")


## El médico que llegue antes de que se muera.
static func _mandar_medico(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	var caido := sim.herido(cual.quien)
	if caido == null or not cual.enviados.is_empty() and not mando.enviados(sim, cual).is_empty():
		return
	var mejor: Unidad = null
	var llega := (caido.muere_en - sim.tick) / float(TICKS) - 2.0
	var hay := false
	for unidad in sim.unidades:
		if unidad.bando != cual.bando or not unidad.datos.sana or unidad.atiende or unidad.encargo > 0 \
				or not (unidad.de_reserva or (_puede(oficial, cual, Oficial.Permiso.TODO) and unidad.tarea == null and not unidad.mantener)):
			continue
		hay = true
		var tarda := unidad.posicion.distance_to(caido.posicion) * RODEO / unidad.datos.velocidad
		if tarda < llega:
			llega = tarda
			mejor = unidad
	if mejor == null:
		_negar(sim, mando, oficial, cual, &"medico_lejos" if hay else &"sin_medico")
	elif not _puede(oficial, cual, Oficial.Permiso.RESERVA):
		_proponer(sim, mando, oficial, cual, &"medico")
	else:
		_mandar(sim, Orden.atender(cual.bando, [mejor.id], caido.id))
		var solo: Array[Unidad] = [mejor]
		_van(sim, mando, oficial, cual, solo, &"medico")


## --- Reclutar ---

## Pide lo que haga falta en el edificio propio más próximo. Devuelve si ya se está en eso.
static func _reclutar(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion, falta: Vector2) -> bool:
	if sim.tick < oficial.recluta_en:
		return true
	var que := _que_reclutar(sim, oficial, cual.lugar, falta)
	if que.is_empty():
		return false
	if not _puede(oficial, cual, Oficial.Permiso.TODO):
		_proponer(sim, mando, oficial, cual, &"reclutar")
		return true
	_mandar(sim, Orden.reclutar(oficial.bando, que.edificio, que.cual))
	oficial.recluta_en = sim.tick + TICKS_ENTRE_RECLUTAS
	cual.autorizada = false
	cual.rama = oficial.datos.rama
	cual.motivo = &"reclutar"
	mando._anotar(sim, cual, Mando.Clase.RECLUTA)
	return true


## {edificio, cual}: lo que más sirve de lo que se puede pagar sin tocar lo del jugador, o nada.
static func _que_reclutar(sim: Simulacion, oficial: Oficial, lugar: Vector2, falta: Vector2) -> Dictionary:
	var dinero := sim.economia.suministros[oficial.bando] - oficial.datos.ahorro
	var mejor := {}
	var vale := 0.0
	for edificio in sim.edificios:
		if edificio.bando != oficial.bando or edificio.vida <= 0.0 or not edificio.terminado() or not edificio.cola.is_empty():
			continue
		for i in edificio.datos.opciones():
			var gente := edificio.datos.miembros_de(i)
			if edificio.datos.costo_de(i) > dinero or gente[0].es_vehiculo != (oficial.datos.rama == DatosOficial.Rama.MECANIZADOS) \
					or gente.any(Acarreo.es_camion) or sim.impedimento_recluta(edificio, i) != Simulacion.Impedimento.NINGUNO:
				continue
			var trae := Vector2.ZERO
			for datos in gente:
				trae += _fuerza_de(datos)
			var sirve := minf(trae.x, falta.x) + 2.0 * minf(trae.y, falta.y)
			sirve = sirve / edificio.datos.costo_de(i) - 0.002 * edificio.centro().distance_to(lugar)
			if sirve > vale:
				vale = sirve
				mejor = {edificio = edificio.id, cual = i}
	return mejor


static func _fuerza_de(datos: DatosUnidad) -> Vector2:
	var muestra := Unidad.new()
	muestra.datos = datos
	muestra.vida = datos.vida
	return Vector2.ZERO if datos.arma.indirecta else Mando.fuerza(muestra)


## --- Mecanizados y artillería ---

static func _mecanizados(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	match cual.tipo:
		Peticion.Tipo.AVERIA:
			_recoger(sim, mando, oficial, cual)
			return
		Peticion.Tipo.AEREO:
			_tapar_el_cielo(sim, mando, oficial, cual)
			return
	var primero := oficial.datos.apoyo_primero or cual.tipo == Peticion.Tipo.FUEGO
	if primero and _bombardear(sim, mando, oficial, cual):
		return
	if oficial.datos.teme_cohetes and not _es_el_puesto(sim, cual) and _enemigos(sim, cual.bando, cual.blanco).any(
			func(u: Unidad) -> bool: return not u.datos.es_vehiculo and u.datos.arma.contra_vehiculos > 1.0):
		if primero or not _bombardear(sim, mando, oficial, cual):
			_negar(sim, mando, oficial, cual, &"cohetes")
		return
	if not primero and mando.falta(sim, cual, oficial.datos.ventaja) != Vector2.ZERO \
			and libres(sim, mando, oficial, cual.lugar, _puede(oficial, cual, Oficial.Permiso.TODO)).is_empty() \
			and _bombardear(sim, mando, oficial, cual):
		return
	_reforzar(sim, mando, oficial, cual, &"vehiculos")


## Un vehículo dañado va al taller y, ya reparado, vuelve a donde estaba.
static func _recoger(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	var roto := sim.unidad(cual.quien)
	if roto == null or roto.encargo == cual.id:
		return
	if not Repliegue.hay_taller(sim, cual.bando):
		_negar(sim, mando, oficial, cual, &"sin_taller")
	elif not _puede(oficial, cual, Oficial.Permiso.RESERVA if roto.de_reserva else Oficial.Permiso.TODO):
		_proponer(sim, mando, oficial, cual, &"taller")
	else:
		_mandar(sim, Orden.replegar(cual.bando, [roto.id]))
		var solo: Array[Unidad] = [roto]
		_van(sim, mando, oficial, cual, solo, &"taller")


static func _tapar_el_cielo(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	if not mando.enviados(sim, cual).is_empty():
		return
	var mejor: Unidad = null
	var cerca := INF
	for unidad in sim.unidades:
		if unidad.bando != cual.bando or unidad.datos.arma.alcance_aereo <= 0.0 or not unidad.datos.es_vehiculo or unidad.encargo > 0 \
				or not (unidad.de_reserva or (_puede(oficial, cual, Oficial.Permiso.TODO) and unidad.tarea == null and not unidad.mantener)):
			continue
		var lejos := unidad.posicion.distance_to(cual.lugar)
		if lejos < cerca:
			cerca = lejos
			mejor = unidad
	if mejor == null:
		_negar(sim, mando, oficial, cual, &"sin_antiaereo")
	elif not _puede(oficial, cual, Oficial.Permiso.RESERVA):
		_proponer(sim, mando, oficial, cual, &"antiaereo")
	else:
		_mandar(sim, Orden.mover(cual.bando, [mejor.id], cual.lugar))
		var solo: Array[Unidad] = [mejor]
		_van(sim, mando, oficial, cual, solo, &"antiaereo")


## Una salva donde estén más juntos, si no hay nadie propio cerca. Devuelve si la mandó.
static func _bombardear(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> bool:
	if sim.tick < cual.fuego_en or cual.blanco == Vector2.INF:
		return false
	var tubos: Array[Unidad] = sim.unidades.filter(func(u: Unidad) -> bool:
		return u.bando == cual.bando and u.datos.arma.indirecta and u.listo_en - sim.tick <= TICKS_LISTOS and not Mando.le_tiran(sim, u) and (u.encargo <= 0 or u.encargo == cual.id) \
			and (u.de_reserva or (_puede(oficial, cual, Oficial.Permiso.TODO) and u.tarea == null)) \
			and u.posicion.distance_to(cual.blanco) <= u.datos.arma.alcance + ACERCA)
	if tubos.is_empty():
		return false
	var punto := _donde_pegar(sim, cual, Combate.abarca(tubos[0].datos.arma))
	if punto == Vector2.INF:
		return false
	if not _puede(oficial, cual, Oficial.Permiso.RESERVA):
		_proponer(sim, mando, oficial, cual, &"bombardear")
		return true
	tubos.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		var de_a := a.posicion.distance_squared_to(punto)
		var de_b := b.posicion.distance_squared_to(punto)
		return a.id < b.id if de_a == de_b else de_a < de_b)
	var tiran := tubos.slice(0, TUBOS)
	_mandar(sim, Orden.bombardear(cual.bando, _ids(tiran), punto))
	cual.fuego_en = sim.tick + TICKS_ENTRE_SALVAS
	_van(sim, mando, oficial, cual, tiran, &"bombardear")
	return true


## Donde hay más enemigos quietos juntos y ninguno de los nuestros. INF si no hay dónde.
static func _donde_pegar(sim: Simulacion, cual: Peticion, radio: float) -> Vector2:
	var quietos := _enemigos(sim, cual.bando, cual.blanco, Mando.RADIO_PROPIO).filter(func(u: Unidad) -> bool: return not u.camina())
	var mejor := Vector2.INF
	var vale := 0.0
	for enemigo: Unidad in quietos:
		var suma := 0.0
		for otro: Unidad in quietos:
			if otro.posicion.distance_to(enemigo.posicion) <= maxf(radio, JUNTOS):
				suma += otro.datos.costo * (0.4 if otro.datos.blindado else 1.0)
		if suma > vale and not _hay_propios(sim, cual.bando, enemigo.posicion, radio + MARGEN_PROPIO):
			vale = suma
			mejor = enemigo.posicion
	return mejor


static func _hay_propios(sim: Simulacion, bando: int, lugar: Vector2, radio: float) -> bool:
	return (sim.unidades + sim.heridos).any(func(u: Unidad) -> bool:
		return u.bando == bando and (u.posicion.distance_to(lugar) <= radio or u.destino_final().distance_to(lugar) <= radio))


## --- Aire ---

static func _aire(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	if mando.falta(sim, cual, oficial.datos.ventaja) == Vector2.ZERO and cual.tipo != Peticion.Tipo.FUEGO:
		return
	var por_que := &"sin_blanco"
	var modos := [Aviacion.HELICOPTERO, Aviacion.PARACAIDISTAS, Aviacion.AVION] if oficial.datos.apoyo_primero \
		else [Aviacion.AVION, Aviacion.HELICOPTERO, Aviacion.PARACAIDISTAS]
	for cual_nave: int in modos:
		var orden := _vuelo(sim, mando, oficial, cual, cual_nave)
		if orden == null:
			continue
		var no := sim.aviacion.impedimento(sim, cual.bando, cual_nave, orden.destino)
		if no != Simulacion.Impedimento.NINGUNO:
			por_que = {Simulacion.Impedimento.SIN_TALLER: &"sin_taller_aire", Simulacion.Impedimento.EN_ESPERA: &"en_espera",
				Simulacion.Impedimento.SIN_SUMINISTROS: &"sin_dinero"}.get(no, &"sin_blanco")
			continue
		var queda := sim.economia.suministros[cual.bando] - Aviacion.CATALOGO[cual_nave].costo
		if not _puede(oficial, cual, Oficial.Permiso.RESERVA) or (queda < oficial.datos.ahorro and not _puede(oficial, cual, Oficial.Permiso.TODO)):
			_proponer(sim, mando, oficial, cual, [&"avion", &"helicoptero", &"paracaidistas"][cual_nave])
			return
		_mandar(sim, orden)
		cual.piensa_en[DatosOficial.Rama.AIRE] = sim.tick + 20 * TICKS
		_van(sim, mando, oficial, cual, [] as Array[Unidad], [&"avion", &"helicoptero", &"paracaidistas"][cual_nave])
		return
	_negar(sim, mando, oficial, cual, por_que)


## La orden para mandar esa nave, o null si no conviene.
static func _vuelo(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion, nave: int) -> Orden:
	var blanco := cual.blanco if cual.blanco != Vector2.INF else cual.lugar
	match nave:
		Aviacion.AVION:
			return _franja(sim, oficial, cual, blanco)
		Aviacion.HELICOPTERO:
			var con_antiaereo := _enemigos(sim, cual.bando, blanco, CIELO_CERRADO).any(func(u: Unidad) -> bool: return u.datos.arma.alcance_aereo > 0.0)
			if con_antiaereo or cual.gente + cual.blindados < oficial.datos.vale or sim.aviacion.de(cual.bando, Aviacion.HELICOPTERO):
				return null
			return Orden.aereo(cual.bando, nave, cual.lugar.lerp(blanco, 0.4))
	# Paracaidistas: solo si nadie más llega y hay dónde caer.
	var punto := cual.lugar + blanco.direction_to(cual.lugar) * DETRAS
	if cual.tipo not in [Peticion.Tipo.REFUERZO, Peticion.Tipo.DEFENDER] or cual.gente == 0.0 or not mando.enviados(sim, cual).is_empty() \
			or not _enemigos(sim, cual.bando, punto, LEJOS_DEL_ENEMIGO).is_empty():
		return null
	return Orden.aereo(cual.bando, nave, punto)


## La franja que más quema sin tocar a nadie propio, o null si no lo vale.
static func _franja(sim: Simulacion, oficial: Oficial, cual: Peticion, blanco: Vector2) -> Orden:
	var datos := Aviacion.CATALOGO[Aviacion.AVION]
	var medio := Aviacion.largo(datos) / 2.0
	var quietos := _enemigos(sim, cual.bando, blanco, Mando.RADIO_PROPIO).filter(func(u: Unidad) -> bool: return not u.camina())
	var propios := (sim.unidades + sim.heridos).filter(func(u: Unidad) -> bool: return u.bando == cual.bando)
	var mejor: Orden = null
	var vale := oficial.datos.vale
	for centro: Unidad in quietos.slice(0, 6):
		for cuarto in 4:
			var eje := Vector2.from_angle(cuarto * PI / 4.0)
			var dentro := func(u: Unidad, holgura: float) -> bool:
				var hasta := u.posicion - centro.posicion
				return absf(hasta.dot(eje)) <= medio + holgura and absf(hasta.dot(eje.orthogonal())) <= datos.radio + holgura
			var suma := 0.0
			for enemigo: Unidad in quietos:
				if dentro.call(enemigo, 0.0):
					suma += enemigo.datos.costo * (0.5 if enemigo.datos.blindado or enemigo.dentro else 1.0)
			if suma > vale and not propios.any(func(u: Unidad) -> bool: return dentro.call(u, 3.0)):
				vale = suma
				mejor = Orden.aereo(cual.bando, Aviacion.AVION, centro.posicion, cuarto * PI / 4.0)
	return mejor


## --- Ya en camino ---

## Cada segundo: que las ametralladoras fijen, tapar con humo a los clavados, buscar otro
## ángulo si no ven a nadie y sacar a los que ya no pueden.
static func _dirigir(sim: Simulacion, mando: Mando, oficial: Oficial, cual: Peticion) -> void:
	var son_vehiculos := oficial.datos.rama == DatosOficial.Rama.MECANIZADOS
	var van := mando.enviados(sim, cual).filter(func(u: Unidad) -> bool:
		return u.datos.es_vehiculo == son_vehiculos and not Repliegue.va(u) and not u.datos.arma.indirecta and not u.datos.sana)
	if van.is_empty() or cual.tipo not in Mando.DE_PELEA or cual.motivo == &"retirada":
		return
	var suyos: Array[Unidad] = []
	suyos.assign(van)
	if son_vehiculos:
		var mal := suyos.filter(func(u: Unidad) -> bool: return u.vida < u.datos.vida * Mando.VEHICULO_MAL and Mando.le_tiran(sim, u))
		if not mal.is_empty():
			_mandar(sim, Orden.replegar(cual.bando, _ids(mal)))
			return
	else:
		if _los_arrollan(sim, suyos):
			_mandar(sim, Orden.replegar(cual.bando, _ids(suyos)))
			cual.motivo = &"perdido"
			mando.cambiar(sim, cual, Peticion.Estado.NEGADA)
			cual.piensa_en[oficial.datos.rama] = sim.tick + Mando.TICKS_INSISTE * 2
			mando._anotar(sim, cual, Mando.Clase.NIEGA)
			return
		_fijar(sim, suyos)
		if oficial.datos.humo:
			_tapar(sim, suyos)
	if sim.tick < cual.empuja_en or suyos.any(func(u: Unidad) -> bool: return u.camina() or u.objetivo != 0):
		return
	cual.empuja_en = sim.tick + TICKS_ENTRE_EMPUJONES
	var enemigos := _enemigos(sim, cual.bando, cual.lugar)
	if enemigos.is_empty():
		var punto := mando.por_recuperar(sim, cual)
		if punto and not son_vehiculos:
			# Basta el pelotón que esté más cerca: los demás siguen cuidando.
			var cerca := suyos[0]
			for unidad in suyos:
				if unidad.posicion.distance_squared_to(punto.lugar) < cerca.posicion.distance_squared_to(punto.lugar):
					cerca = unidad
			if not punto.contiene(cerca.posicion):
				_mandar(sim, Orden.avanzar(cual.bando, _ids(suyos.filter(func(u: Unidad) -> bool:
					return Mando.numero_de(u) == Mando.numero_de(cerca))), punto.lugar))
		return
	var plan: Variant = Maniobra.hacia(sim, suyos, enemigos[0].posicion, enemigos.slice(0, 5), cual.lugar, true, [] as Array[float])
	if plan:
		_mandar(sim, Orden.avanzar(cual.bando, _ids(suyos), plan.punto))


## Si donde están ya son muy pocos contra lo que ven, y les están tirando.
static func _los_arrollan(sim: Simulacion, suyos: Array[Unidad]) -> bool:
	if not suyos.any(func(u: Unidad) -> bool: return Mando.le_tiran(sim, u)):
		return false
	var medio := Maniobra.centro_de(suyos)
	var de_ellos := 0.0
	for enemigo in _enemigos(sim, suyos[0].bando, medio):
		if not enemigo.datos.blindado:
			de_ellos += Mando.fuerza(enemigo).x
	var propios := sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == suyos[0].bando)
	var nuestros: Array[Unidad] = []
	nuestros.assign(propios)
	return Mando.cuanta(nuestros, medio).x < de_ellos * ARROLLADOS


## Sus ametralladoras barren a quien se cubre, para que los demás lo rodeen.
static func _fijar(sim: Simulacion, suyos: Array[Unidad]) -> void:
	var barridos: PackedVector2Array = []
	for unidad in suyos:
		if Combate.barre(unidad):
			barridos.append(unidad.tarea.destino)
	for unidad in suyos:
		var arma := unidad.datos.arma
		if arma.barrido <= 0.0 or unidad.dentro or unidad.esta_suprimida() or (unidad.tarea and unidad.tarea.tipo != Orden.Tipo.AVANZAR):
			continue
		for enemigo in _enemigos(sim, unidad.bando, unidad.posicion, unidad.alcance()):
			if enemigo.datos.es_vehiculo or enemigo.camina() or (enemigo.dentro == 0
					and sim.mapa.mejor_cobertura(Vector2i(enemigo.posicion.floor())) == MapaSim.Cobertura.NINGUNA):
				continue
			var punto := Combate.lo_que_barre(sim, unidad.posicion, enemigo.posicion)
			if Array(barridos).any(func(l: Vector2) -> bool: return l.distance_to(punto) < 3.0) or not Combate.puede_barrer(sim, unidad, punto):
				continue
			barridos.append(punto)
			_mandar(sim, Orden.suprimir(unidad.bando, [unidad.id], punto))
			break


static func _tapar(sim: Simulacion, suyos: Array[Unidad]) -> void:
	var tienen := suyos.filter(func(u: Unidad) -> bool: return Granadas.lista(sim, u, Granadas.HUMO))
	if tienen.is_empty():
		return
	for unidad in suyos:
		if not unidad.esta_suprimida():
			continue
		for rival in sim.unidades:
			if rival.bando == unidad.bando or rival.objetivo != unidad.id or not sim.es_visible(rival) \
					or rival.posicion.distance_to(unidad.posicion) < Comandante.TIRO_LEJANO or sim.mapa.hay_humo(unidad.posicion, rival.posicion):
				continue
			var punto := unidad.posicion.move_toward(rival.posicion, Comandante.HUMO_POR_DELANTE)
			if tienen.any(func(u: Unidad) -> bool: return Granadas.alcanza(sim, u, Granadas.HUMO, punto)):
				_mandar(sim, Orden.lanzar(unidad.bando, _ids(tienen), Granadas.HUMO, punto))
				return


## Los que fueron vuelven a donde estaban. Los que quedaron mal pasan antes por el hospital o el taller.
static func regresar(sim: Simulacion, van: Array[Unidad]) -> void:
	var grupos: Dictionary[int, Array] = {}
	for unidad in van:
		grupos.get_or_add(Mando.numero_de(unidad), []).append(unidad)
	for numero in grupos:
		var suyos: Array[Unidad] = []
		suyos.assign(grupos[numero])
		var medio := Vector2.ZERO
		var vida := 0.0
		for unidad in suyos:
			medio += unidad.vuelve_a / suyos.size()
			vida += unidad.vida / unidad.datos.vida / suyos.size()
			unidad.encargo = 0
		if vida < 0.6 and suyos[0].de_reserva:
			_mandar(sim, Orden.replegar(suyos[0].bando, _ids(suyos)))
		elif suyos[0].vuelve_a != Vector2.INF:
			_mandar(sim, Orden.mover(suyos[0].bando, _ids(suyos), medio))


## --- Sin que nadie se lo pida ---

static func _prevenir(sim: Simulacion, mando: Mando, oficial: Oficial) -> void:
	if oficial.permiso == Oficial.Permiso.PREGUNTA:
		return
	var reserva := _reserva(sim, oficial)
	var viene := mando.alerta[oficial.bando]
	var a_cubrir: Array[Array] = []
	for numero in reserva:
		var gente: Array[Unidad] = []
		gente.assign(reserva[numero])
		if gente.any(func(u: Unidad) -> bool: return u.camina() or u.objetivo != 0 or Mando.le_tiran(sim, u)):
			continue
		if (viene == Vector2.INF and gente[0].encargo == APOSTADO) or (gente[0].encargo == CURANDOSE and _ya_estan(sim, gente)):
			regresar(sim, gente)
		elif _hay_que_curar(sim, gente):
			for unidad in gente:
				if unidad.encargo == 0:
					unidad.vuelve_a = unidad.destino_final()
				unidad.encargo = CURANDOSE
			_mandar(sim, Orden.replegar(oficial.bando, _ids(gente)))
		elif viene != Vector2.INF and gente[0].encargo != APOSTADO:
			a_cubrir.append(gente)
	if not a_cubrir.is_empty():
		_apostar(sim, oficial, a_cubrir, viene)
	if oficial.permiso == Oficial.Permiso.TODO and reserva.size() < maxi(oficial.datos.guarda, 1) and sim.tick >= oficial.recluta_en \
			and oficial.datos.rama == DatosOficial.Rama.INFANTERIA:
		var casa := sim.nucleo(oficial.bando)
		var que := _que_reclutar(sim, oficial, casa.centro(), Vector2(200.0, 0.0)) if casa else {}
		if not que.is_empty():
			_mandar(sim, Orden.reclutar(oficial.bando, que.edificio, que.cual))
			oficial.recluta_en = sim.tick + TICKS_ENTRE_RECLUTAS * 2


## Los pelotones, o vehículos, de su rama que están en la reserva y sin encargo, por número.
static func _reserva(sim: Simulacion, oficial: Oficial) -> Dictionary[int, Array]:
	var salen: Dictionary[int, Array] = {}
	for unidad in sim.unidades:
		if unidad.bando == oficial.bando and unidad.de_reserva and unidad.encargo <= 0 and not Acarreo.es_camion(unidad.datos) \
				and unidad.datos.es_vehiculo == (oficial.datos.rama == DatosOficial.Rama.MECANIZADOS):
			salen.get_or_add(Mando.numero_de(unidad), []).append(unidad)
	return salen


## Lastimados o incompletos, con un hospital o taller a dónde ir y sin estar ya ahí.
static func _hay_que_curar(sim: Simulacion, gente: Array[Unidad]) -> bool:
	var vida := 0.0
	for unidad in gente:
		vida += unidad.vida / unidad.datos.vida / gente.size()
	if vida > 0.7 and sim.pelotones.faltan(sim, gente[0].escuadra).is_empty():
		return false
	if Economia.atendido(sim, gente[0]):
		return false
	var a_donde := Repliegue.refugio(sim, gente[0])
	return a_donde != null and (a_donde.datos.repara if gente[0].datos.es_vehiculo else a_donde.cura())


## Si ya nadie necesita nada de ahí.
static func _ya_estan(sim: Simulacion, gente: Array[Unidad]) -> bool:
	return gente.all(func(u: Unidad) -> bool: return u.vida > u.datos.vida * Mando.REPARADO) \
		and sim.pelotones.faltan(sim, gente[0].escuadra).is_empty()


## En línea, a cubierto y viendo hacia donde van a llegar, delante del Puesto.
static func _apostar(sim: Simulacion, oficial: Oficial, grupos: Array[Array], viene: Vector2) -> void:
	var casa := sim.nucleo(oficial.bando)
	if casa == null:
		return
	var vehiculos := oficial.datos.rama == DatosOficial.Rama.MECANIZADOS
	var primero: Unidad = grupos[0][0]
	var suyas := sim.rutas_de(primero.datos)
	var hasta := suyas.celda_cercana(viene, suyas.zona(Vector2i(primero.posicion.floor())), {})
	if hasta == BuscadorRutas.NINGUNA:
		return
	# Por donde vendrían ellos, no en línea recta.
	var camino := suyas.ruta(primero.posicion, Vector2(hasta) + Vector2(0.5, 0.5))
	var medio := casa.centro().move_toward(viene, DELANTE)
	for punto in camino:
		if punto.distance_to(casa.centro()) >= DELANTE:
			medio = punto
			break
	var hacia := medio.direction_to(viene)
	# Trazada así, Linea los deja viendo hacia allá.
	var rumbo := -hacia.orthogonal()
	var ancho := FRENTE_DE_PELOTON * grupos.size()
	var atras := -hacia * (10.0 if vehiculos else 0.0)
	for i in grupos.size():
		var gente: Array[Unidad] = []
		gente.assign(grupos[i])
		var desde := medio + atras + rumbo * (i * FRENTE_DE_PELOTON - ancho / 2.0)
		for unidad in gente:
			if unidad.encargo == 0:
				unidad.vuelve_a = unidad.destino_final()
			unidad.encargo = APOSTADO
		_mandar(sim, Orden.formar(oficial.bando, _ids(gente), desde + rumbo * 1.0, desde + rumbo * (FRENTE_DE_PELOTON - 1.0)))
	sim.anotar({tipo = Simulacion.Evento.RADIO, clase = Mando.Clase.ALERTA, bando = oficial.bando, rama = oficial.datos.rama,
		lugar = medio, peticion = 0})
