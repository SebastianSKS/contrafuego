class_name Mando
extends RefCounted
## La radio (DISENO.md, "Radio y comandantes"): escucha qué pide cada tropa, lo junta en
## peticiones y se las pasa a los comandantes que haya designado el jugador.
##
## Lo que decide un comandante entra como Orden, con Orden.mando encendido, y solo la obedece
## quien esté bajo su cargo: la reserva o quien él mandó a algún lado. Cualquier orden del
## jugador saca a la unidad de su cargo en el mismo tick (ver Simulacion._aplicar): siempre gana.

## Lo que se cuenta por radio, para que la interfaz lo diga. Va en el evento RADIO.
enum Clase { PIDE, CONTESTA, PROPONE, NIEGA, CUMPLE, SE_PERDIO, DESIGNADO, CAIDO, RECLUTA, ALERTA }

const TICKS_ENTRE_ESCUCHAS := 10
const TICKS_BAJO_FUEGO := 3 * Simulacion.TICKS_POR_SEGUNDO
## Metros alrededor de quien pide en los que cuentan los enemigos y los propios.
const RADIO_ENEMIGO := 45.0
const RADIO_PROPIO := 30.0
## Dos que piden lo mismo a menos de esto son una sola llamada.
const MISMO_LUGAR := 28.0
## Con esta desventaja se pide ayuda, y con esta parte del pelotón perdida.
const LOS_SUPERAN := 1.2
const DIEZMADO := 0.4
const HERIDO_LEJOS := 14.0
const VEHICULO_MAL := 0.45
const REPARADO := 0.95
const HELICOPTERO_ENCIMA := 50.0
## Parte de lo que vale un blindado que hace falta en cohetes o cañones para pararlo.
const CONTRA_BLINDADO := 0.55
## Sin que haga falta esto se olvida; si ya van en camino, esperan más para no irse antes de tiempo.
const TICKS_OLVIDO := 4 * Simulacion.TICKS_POR_SEGUNDO
const TICKS_DE_CALMA := 12 * Simulacion.TICKS_POR_SEGUNDO
## Lo más que se quedan los que fueron por volver a tomar un punto de ahí.
const TICKS_PARA_RECUPERAR := 150 * Simulacion.TICKS_POR_SEGUNDO
## Lo que se deja ver una petición terminada, y lo que ese pelotón tarda en volver a llamar.
const TICKS_A_LA_VISTA := 10 * Simulacion.TICKS_POR_SEGUNDO
## Tras decir que no se puede, vuelve a pensarlo.
const TICKS_INSISTE := 10 * Simulacion.TICKS_POR_SEGUNDO
const NINGUNA := -1

## Si las tropas de ese bando usan la radio. La computadora dirige de otra forma: ver Comandante.
var escucha: Array[bool] = [false, false]
## Por bando y rama, el comandante o null.
var oficiales: Array[Array] = [[null, null, null], [null, null, null]]
## Por bando, a quiénes puede designar: de cada rama, tres.
var candidatos: Array[Array] = [[], []]
var peticiones: Array[Peticion] = []
## Por bando, de dónde viene la ofensiva que se espera, o INF: ver Orden.alerta().
var alerta: PackedVector2Array = [Vector2.INF, Vector2.INF]
## Solo mientras se escucha: dónde está y cuánto pesa cada quien de ese lado.
var _lugares: PackedVector2Array = []
var _fuerzas: PackedVector2Array = []


## Fuerza de esa unidad contra gente (x) y contra blindados (y), en lo que cuesta.
static func fuerza(unidad: Unidad) -> Vector2:
	var vale := unidad.datos.costo * unidad.vida / unidad.datos.vida
	var arma := unidad.datos.arma
	if arma.alcance <= 0.0 and unidad.datos.es_vehiculo:
		return Vector2.ZERO
	if arma.alcance <= 0.0 or unidad.datos.sana or unidad.datos.dron or not unidad.datos.defensas.is_empty():
		return Vector2(vale * 0.25, 0.0)
	if not unidad.datos.es_vehiculo and arma.contra_vehiculos > 1.0:
		return Vector2(vale * 0.35, vale * 2.0)
	if arma.indirecta:
		return Vector2(vale * 0.6, 0.0)
	return Vector2(vale, vale * clampf(arma.contra_vehiculos - 0.1, 0.0, 1.0) if unidad.datos.es_vehiculo else 0.0)


## Con quiénes cuenta como una sola tropa: su pelotón o, si va sola, ella misma.
static func numero_de(unidad: Unidad) -> int:
	return unidad.escuadra if unidad.escuadra and not unidad.datos.es_vehiculo else -unidad.id


## Si todos esos están en la reserva o cumpliendo algo que les mandó un comandante.
static func a_su_cargo(quienes: Array[Unidad]) -> bool:
	return quienes.all(func(u: Unidad) -> bool: return u.de_reserva or u.encargo != 0)


static func le_tiran(sim: Simulacion, unidad: Unidad) -> bool:
	return sim.tick - unidad.bajo_fuego_en <= TICKS_BAJO_FUEGO


func oficial(bando: int, rama: int) -> Oficial:
	return oficiales[bando][rama]


func peticion(id: int) -> Peticion:
	for actual in peticiones:
		if actual.id == id:
			return actual
	return null


func avanzar(sim: Simulacion) -> void:
	for bando in 2:
		if not escucha[bando]:
			continue
		if sim.tick % TICKS_ENTRE_ESCUCHAS == bando:
			_escuchar(sim, bando)
			_revisar(sim, bando)
		for actual: Oficial in oficiales[bando]:
			if actual and sim.edificio(actual.edificio) == null:
				_cae(sim, actual)
			elif actual:
				EstadoMayor.avanzar(sim, self, actual)


## --- A quién se designa ---

## Los tres que puede poner al frente de esa rama, por su lugar en "candidatos".
func opciones(bando: int, rama: int) -> PackedInt32Array:
	var salen: PackedInt32Array = []
	for i in candidatos[bando].size():
		if candidatos[bando][i].rama == rama:
			salen.append(i)
	return salen


## La rama que se dirige desde ese edificio, o NINGUNA.
static func rama_de(edificio: Edificio) -> int:
	if edificio.datos.es_nucleo:
		return DatosOficial.Rama.AIRE
	if edificio.datos.repara:
		return DatosOficial.Rama.MECANIZADOS
	return DatosOficial.Rama.INFANTERIA if edificio.datos.dirige_infanteria else NINGUNA


## Lo que impide designar a ese candidato en ese edificio, o NINGUNO.
func impedimento(sim: Simulacion, en: Edificio, cual: int) -> Simulacion.Impedimento:
	if not en.terminado():
		return Simulacion.Impedimento.SIN_TERMINAR
	var suyo: Oficial = oficiales[en.bando][rama_de(en)]
	if suyo and suyo.datos == candidatos[en.bando][cual]:
		return Simulacion.Impedimento.YA_HAY
	if sim.economia.suministros[en.bando] < candidatos[en.bando][cual].costo:
		return Simulacion.Impedimento.SIN_SUMINISTROS
	return Simulacion.Impedimento.NINGUNO


## Pone a ese candidato en el edificio. Si la rama ya tenía comandante, lo releva.
func designar(sim: Simulacion, en: Edificio, cual: int) -> void:
	if cual < 0 or cual >= candidatos[en.bando].size():
		return
	var datos: DatosOficial = candidatos[en.bando][cual]
	if datos.rama != rama_de(en) or impedimento(sim, en, cual) != Simulacion.Impedimento.NINGUNO:
		return
	sim.economia.mover(en.bando, "mando", -datos.costo)
	var nuevo := Oficial.new()
	nuevo.datos = datos
	nuevo.bando = en.bando
	nuevo.edificio = en.id
	var antes: Oficial = oficiales[en.bando][datos.rama]
	if antes:
		nuevo.permiso = antes.permiso
	oficiales[en.bando][datos.rama] = nuevo
	for actual in peticiones:
		if actual.bando == en.bando:
			actual.piensa_en[datos.rama] = sim.tick + roundi(datos.respuesta * Simulacion.TICKS_POR_SEGUNDO)
	sim.anotar({tipo = Simulacion.Evento.RADIO, clase = Clase.DESIGNADO, bando = en.bando, rama = datos.rama,
		lugar = en.centro(), peticion = 0})


func relevar(bando: int, rama: int) -> void:
	if rama >= 0 and rama < 3:
		oficiales[bando][rama] = null


func permitir(bando: int, rama: int, hasta: int) -> void:
	if rama >= 0 and rama < 3 and oficiales[bando][rama] and hasta in Oficial.Permiso.values():
		oficiales[bando][rama].permiso = hasta


func _cae(sim: Simulacion, caido: Oficial) -> void:
	oficiales[caido.bando][caido.datos.rama] = null
	sim.anotar({tipo = Simulacion.Evento.RADIO, clase = Clase.CAIDO, bando = caido.bando, rama = caido.datos.rama,
		lugar = sim.edificios[-caido.edificio - 1].centro(), quien = caido.datos.nombre, peticion = 0})


## --- Lo que se oye ---

func _escuchar(sim: Simulacion, bando: int) -> void:
	var vistos: Array[Unidad] = []
	var propios: Array[Unidad] = []
	var grupos: Dictionary[int, Array] = {}
	var llaman: Dictionary[int, bool] = {}
	# Lo que pesa cada quien se calcula una vez: con cien soldados sueltos pidiendo, era un tirón.
	_lugares.clear()
	_fuerzas.clear()
	for unidad in sim.unidades:
		if unidad.bando != bando:
			if sim.es_visible(unidad):
				vistos.append(unidad)
		elif not Acarreo.es_camion(unidad.datos):
			propios.append(unidad)
			_lugares.append(unidad.posicion)
			_fuerzas.append(fuerza(unidad))
			var numero := numero_de(unidad)
			grupos.get_or_add(numero, []).append(unidad)
			if le_tiran(sim, unidad):
				llaman[numero] = true
	for numero in grupos:
		if llaman.has(numero):
			var suyos: Array[Unidad] = []
			suyos.assign(grupos[numero])
			_oir_peloton(sim, bando, numero, suyos, vistos)
	_oir_heridos(sim, bando, propios)
	_oir_vehiculos(sim, bando, propios)
	_oir_obras(sim, bando, vistos)


func _oir_peloton(sim: Simulacion, bando: int, numero: int, suyos: Array[Unidad], vistos: Array[Unidad]) -> void:
	var lugar := Maniobra.centro_de(suyos)
	for nave in sim.aviacion.naves:
		if nave.bando != bando and nave.datos.arma and nave.vida > 0.0 and nave.posicion.distance_to(lugar) <= HELICOPTERO_ENCIMA:
			var arriba := _pedir(sim, bando, Peticion.Tipo.AEREO, lugar, suyos[0].id, numero)
			if arriba:
				arriba.blanco = nave.posicion
	var enfrente := _enfrente(vistos, lugar)
	if enfrente.is_empty():
		return
	var de_ellos := Vector2.ZERO
	for enemigo in enfrente:
		de_ellos += _amenaza(enemigo)
	var nuestra := _la_nuestra(lugar)
	var tipo := -1
	if de_ellos.y * CONTRA_BLINDADO > nuestra.y:
		tipo = Peticion.Tipo.BLINDADO
	elif de_ellos.x > nuestra.x * LOS_SUPERAN or _diezmado(sim, suyos):
		tipo = Peticion.Tipo.REFUERZO
	elif suyos.filter(func(u: Unidad) -> bool: return u.esta_suprimida()).size() * 2 >= suyos.size():
		tipo = Peticion.Tipo.FUEGO
	if tipo == -1:
		return
	var pide := _pedir(sim, bando, tipo, lugar, suyos[0].id, numero)
	if pide:
		_medir(pide, enfrente, de_ellos, nuestra)


## Lo que hay enfrente y lo que ya hay de este lado. Si creció, vale lo nuevo.
static func _medir(pide: Peticion, enfrente: Array[Unidad], de_ellos: Vector2, nuestra: Vector2) -> void:
	pide.gente = de_ellos.x
	pide.blindados = de_ellos.y
	pide.propia = nuestra
	var suma := Vector2.ZERO
	var pesos := 0.0
	for enemigo in enfrente:
		# Los de cerca son los que aprietan.
		var peso := 1.0 / (6.0 + enemigo.posicion.distance_to(pide.lugar))
		suma += enemigo.posicion * peso
		pesos += peso
	pide.blanco = suma / pesos


## Los que se ven cerca de ese lugar.
static func _enfrente(vistos: Array[Unidad], lugar: Vector2) -> Array[Unidad]:
	var salen: Array[Unidad] = []
	for unidad in vistos:
		if unidad.posicion.distance_squared_to(lugar) <= RADIO_ENEMIGO * RADIO_ENEMIGO:
			salen.append(unidad)
	return salen


## Lo que pesa un enemigo: si es blindado, lo que hay que juntar contra él; si no, su gente.
static func _amenaza(enemigo: Unidad) -> Vector2:
	var vale := enemigo.datos.costo * enemigo.vida / enemigo.datos.vida
	return Vector2(0.0, vale) if enemigo.datos.blindado else Vector2(vale, 0.0)


## Lo mismo que "cuanta", con lo que se midió al empezar a escuchar.
func _la_nuestra(lugar: Vector2) -> Vector2:
	var suma := Vector2.ZERO
	for i in _lugares.size():
		if _lugares[i].distance_squared_to(lugar) <= RADIO_PROPIO * RADIO_PROPIO:
			suma += _fuerzas[i]
	return suma


## La fuerza propia que hay cerca de un lugar.
static func cuanta(propios: Array[Unidad], lugar: Vector2, radio := RADIO_PROPIO) -> Vector2:
	var suma := Vector2.ZERO
	for unidad in propios:
		if unidad.posicion.distance_squared_to(lugar) <= radio * radio:
			suma += fuerza(unidad)
	return suma


func _diezmado(sim: Simulacion, suyos: Array[Unidad]) -> bool:
	var completo: int = sim.pelotones.lista.get(suyos[0].escuadra, []).size()
	return completo > 2 and suyos.size() <= completo * DIEZMADO


func _oir_heridos(sim: Simulacion, bando: int, propios: Array[Unidad]) -> void:
	for caido in sim.heridos:
		if caido.bando != bando or caido.muere_en - sim.tick < 6 * Simulacion.TICKS_POR_SEGUNDO or Economia.atendido(sim, caido):
			continue
		if propios.any(func(u: Unidad) -> bool: return u.atiende == caido.id or u.arrastra == caido.id \
				or (u.datos.sana and u.posicion.distance_to(caido.posicion) <= HERIDO_LEJOS)):
			continue
		_pedir(sim, bando, Peticion.Tipo.MEDICO, caido.posicion, caido.id, caido.escuadra)


func _oir_vehiculos(sim: Simulacion, bando: int, propios: Array[Unidad]) -> void:
	for unidad in propios:
		if unidad.datos.es_vehiculo and unidad.vida < unidad.datos.vida * VEHICULO_MAL and not Repliegue.va(unidad) \
				and unidad.repara_hasta < sim.tick and not Economia.atendido(sim, unidad):
			_pedir(sim, bando, Peticion.Tipo.AVERIA, unidad.posicion, unidad.id, -unidad.id)


## Un edificio al que le tiran o un punto que les están quitando, sin tropa que alcance ahí.
func _oir_obras(sim: Simulacion, bando: int, vistos: Array[Unidad]) -> void:
	for edificio in sim.edificios:
		if edificio.bando == bando and edificio.vida > 0.0 and sim.tick - edificio.atacado_en <= TICKS_BAJO_FUEGO:
			_oir_lugar(sim, bando, edificio.centro(), edificio.id, vistos)
	for punto in sim.economia.puntos:
		if punto.bando == bando and (punto.disputado or absf(punto.dominio) < 0.95):
			_oir_lugar(sim, bando, punto.lugar, 0, vistos)


func _oir_lugar(sim: Simulacion, bando: int, lugar: Vector2, quien: int, vistos: Array[Unidad]) -> void:
	var enfrente := _enfrente(vistos, lugar)
	if enfrente.is_empty():
		return
	var de_ellos := Vector2.ZERO
	for enemigo in enfrente:
		de_ellos += _amenaza(enemigo)
	var nuestra := _la_nuestra(lugar)
	if de_ellos.x <= nuestra.x and de_ellos.y * CONTRA_BLINDADO <= nuestra.y:
		return
	var pide := _pedir(sim, bando, Peticion.Tipo.DEFENDER, lugar, quien, 0)
	if pide:
		_medir(pide, enfrente, de_ellos, nuestra)


const DE_PELEA: Array[Peticion.Tipo] = [Peticion.Tipo.REFUERZO, Peticion.Tipo.BLINDADO, Peticion.Tipo.FUEGO, Peticion.Tipo.DEFENDER]


## La petición abierta para eso, nueva o la que ya había cerca. Null si ese pelotón acaba de cerrar una.
func _pedir(sim: Simulacion, bando: int, tipo: Peticion.Tipo, lugar: Vector2, quien: int, escuadra: int) -> Peticion:
	var de_pelea := tipo in DE_PELEA
	for actual in peticiones:
		if actual.bando != bando or (actual.tipo in DE_PELEA) != de_pelea or (not de_pelea and actual.tipo != tipo):
			continue
		# Un vehículo roto es uno; lo demás se junta: un médico atiende a todos los que estén ahí.
		var misma := actual.quien == quien if tipo == Peticion.Tipo.AVERIA else (escuadra != 0 and actual.escuadra == escuadra) \
			or actual.lugar.distance_to(lugar) <= MISMO_LUGAR
		if not misma:
			continue
		if not actual.abierta():
			return null
		actual.vigente = sim.tick
		if tipo == Peticion.Tipo.MEDICO and sim.herido(actual.quien) == null:
			actual.quien = quien
		if actual.escuadra == escuadra or escuadra == 0:
			actual.lugar = lugar
		if de_pelea and tipo == Peticion.Tipo.BLINDADO and actual.tipo != tipo:
			# Llegó un blindado: ya no es la misma llamada.
			actual.tipo = tipo
			_anotar(sim, actual, Clase.PIDE)
		return actual
	var nueva := Peticion.new()
	nueva.id = sim.nuevo_id()
	nueva.tipo = tipo
	nueva.bando = bando
	nueva.lugar = lugar
	nueva.quien = quien
	nueva.escuadra = escuadra
	nueva.desde = sim.tick
	nueva.vigente = sim.tick
	nueva.cambio_en = sim.tick
	for rama in 3:
		var suyo: Oficial = oficiales[bando][rama]
		if suyo:
			nueva.piensa_en[rama] = sim.tick + roundi(suyo.datos.respuesta * Simulacion.TICKS_POR_SEGUNDO)
	peticiones.append(nueva)
	_anotar(sim, nueva, Clase.PIDE)
	return nueva


func _anotar(sim: Simulacion, cual: Peticion, clase: Clase) -> void:
	sim.anotar({tipo = Simulacion.Evento.RADIO, clase = clase, bando = cual.bando, peticion = cual.id, rama = cual.rama,
		lugar = cual.lugar, motivo = cual.motivo})


## --- En qué va cada una ---

func _revisar(sim: Simulacion, bando: int) -> void:
	var siguen: Array[Peticion] = []
	for actual in peticiones:
		if actual.bando != bando:
			siguen.append(actual)
			continue
		if not actual.abierta():
			if sim.tick - actual.cambio_en <= TICKS_A_LA_VISTA:
				siguen.append(actual)
			continue
		siguen.append(actual)
		var van := enviados(sim, actual)
		if _sigue(sim, actual, van):
			actual.vigente = sim.tick
		var callada := sim.tick - actual.vigente
		if actual.estado == Peticion.Estado.EN_CAMINO:
			if van.is_empty() and not actual.enviados.is_empty():
				# Cayeron todos, o el jugador se los llevó: que lo piense otra vez.
				actual.enviados = []
				cambiar(sim, actual, Peticion.Estado.ABIERTA)
			elif callada > (TICKS_DE_CALMA if actual.tipo in DE_PELEA else 0):
				_cerrar(sim, actual, van)
		elif callada > TICKS_OLVIDO:
			cambiar(sim, actual, Peticion.Estado.OLVIDADA)
	peticiones = siguen


## Si quienes fueron todavía tienen qué hacer ahí.
func _sigue(sim: Simulacion, cual: Peticion, van: Array[Unidad]) -> bool:
	match cual.tipo:
		Peticion.Tipo.MEDICO:
			return cual.estado == Peticion.Estado.EN_CAMINO and sim.herido(cual.quien) != null
		Peticion.Tipo.AVERIA:
			var roto := sim.unidad(cual.quien)
			return cual.estado == Peticion.Estado.EN_CAMINO and roto != null and roto.vida < roto.datos.vida * REPARADO
	return van.any(func(u: Unidad) -> bool: return u.objetivo != 0 or le_tiran(sim, u)) \
		or (not van.is_empty() and por_recuperar(sim, cual) != null)


## El punto de ahí que hay que volver a tomar antes de regresar, o null.
func por_recuperar(sim: Simulacion, cual: Peticion) -> PuntoSuministro:
	if sim.tick - cual.desde > TICKS_PARA_RECUPERAR or cual.tipo not in DE_PELEA:
		return null
	for punto in sim.economia.puntos:
		if punto.bando != cual.bando and punto.lugar.distance_to(cual.lugar) <= RADIO_PROPIO \
				and not sim.mapa.esta_cerrada(Vector2i(punto.lugar.floor())):
			return punto
	return null


## Ya pasó. Los que fueron vuelven a donde estaban; los que quedaron mal, a que los curen.
func _cerrar(sim: Simulacion, cual: Peticion, van: Array[Unidad]) -> void:
	var a_tiempo := cual.tipo not in [Peticion.Tipo.MEDICO, Peticion.Tipo.AVERIA] or sim.unidad(cual.quien) != null
	cambiar(sim, cual, Peticion.Estado.CUMPLIDA if a_tiempo else Peticion.Estado.NEGADA)
	if not a_tiempo:
		cual.motivo = &"tarde"
		_anotar(sim, cual, Clase.SE_PERDIO)
		EstadoMayor.regresar(sim, van)
		return
	_anotar(sim, cual, Clase.CUMPLE)
	for rama in 3:
		if cual.contestaron[rama] and oficiales[cual.bando][rama]:
			oficiales[cual.bando][rama].cumplidas += 1
	EstadoMayor.regresar(sim, van)


## Los que mandó algún comandante y siguen en eso.
func enviados(sim: Simulacion, cual: Peticion) -> Array[Unidad]:
	var van: Array[Unidad] = []
	for id in cual.enviados:
		var unidad := sim.unidad(id)
		if unidad and unidad.encargo == cual.id:
			van.append(unidad)
	return van


func cambiar(sim: Simulacion, cual: Peticion, a: Peticion.Estado) -> void:
	cual.estado = a
	cual.cambio_en = sim.tick


## Lo que todavía falta ahí contra gente (x) y contra blindados (y), sin contar a los que ya van.
func falta(sim: Simulacion, cual: Peticion, ventaja: float) -> Vector2:
	var van := Vector2.ZERO
	for unidad in enviados(sim, cual):
		if unidad.posicion.distance_to(cual.lugar) > RADIO_PROPIO:
			van += fuerza(unidad)
	return Vector2(maxf(cual.gente * ventaja - cual.propia.x - van.x, 0.0),
		maxf(cual.blindados * CONTRA_BLINDADO * ventaja - cual.propia.y - van.y, 0.0))


## El jugador contestó a lo que se le propuso.
func contestar(sim: Simulacion, id: int, bando: int, si: bool) -> void:
	var cual := peticion(id)
	if cual == null or cual.bando != bando or cual.estado != Peticion.Estado.PROPUESTA:
		return
	cual.autorizada = si
	if si:
		cual.piensa_en[cual.rama] = sim.tick
	else:
		cual.motivo = &"no_autorizado"
		for rama in 3:
			cual.piensa_en[rama] = sim.tick + 3 * TICKS_INSISTE
		cambiar(sim, cual, Peticion.Estado.NEGADA)


## --- Guardar ---

func estado() -> Array:
	var suma: Array = [escucha, alerta]
	for bando in 2:
		for actual: Oficial in oficiales[bando]:
			suma.append(actual.resumen() if actual else [])
	for actual in peticiones:
		suma.append(actual.resumen())
	return suma


func guardar() -> Dictionary:
	return {escucha = escucha, alerta = alerta, peticiones = peticiones.map(EstadoPartida.campos),
		candidatos = candidatos.map(func(suyos: Array) -> Array: return suyos.map(func(d: DatosOficial) -> String: return d.resource_path)),
		oficiales = oficiales.map(func(suyos: Array) -> Array:
			return suyos.map(func(o: Oficial) -> Dictionary: return EstadoPartida.campos(o) if o else {}))}


## Las partidas anteriores a la radio siguen sin ella. Devuelve si todo lo que nombra existe.
func restaurar(guardado: Dictionary) -> bool:
	if guardado.is_empty():
		return true
	escucha.assign(guardado.escucha)
	alerta = guardado.alerta
	for datos: Dictionary in guardado.peticiones:
		var nueva := Peticion.new()
		EstadoPartida.poner_campos(nueva, datos)
		peticiones.append(nueva)
	for bando in 2:
		candidatos[bando] = guardado.candidatos[bando].map(EstadoPartida.recurso)
		if candidatos[bando].any(func(d: Resource) -> bool: return not d is DatosOficial):
			return false
		for rama in 3:
			if guardado.oficiales[bando][rama].is_empty():
				continue
			var suyo := Oficial.new()
			if not EstadoPartida.poner_campos(suyo, guardado.oficiales[bando][rama]) or not suyo.datos is DatosOficial:
				return false
			oficiales[bando][rama] = suyo
	return true
