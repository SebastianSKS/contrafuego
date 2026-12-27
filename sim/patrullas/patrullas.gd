class_name Patrullas
extends RefCounted
## Registro de una zona edificio por edificio (DISENO.md, "Patrullar una zona").
##
## El grupo se parte en equipos. Cada uno toma la casa libre más próxima, se acerca,
## deja a la mitad cubriendo dos esquinas opuestas y los demás entran a revisarla.
## Avanzan siempre dispuestos a combatir y retoman el registro al terminar.
##
## Patrullar es una orden: dura hasta que llegue otra (Unidad.patrulla vuelve a 0).
## Aquí solo se reparten tareas normales, así que nada más sabe que existe una patrulla.

enum Paso { ACERCARSE, CUBRIR, ENTRAR, REGISTRAR }

const RADIO_MINIMO := 12.0
const RADIO_NORMAL := 25.0
const RADIO_MAXIMO := 45.0
const TICKS_ENTRE_DECISIONES := 10
const POR_EQUIPO := 4
const EQUIPO_MAXIMO := 6
const ENTRAN_MAXIMO := 3
## Con menos casas que estas, también recorren puntos del terreno.
const POCAS_CASAS := 3
const PUNTOS := 4
## A qué parte del radio quedan esos puntos.
const LEJANIA_PUNTOS := 0.65
## Metros de la puerta a los que se reúnen, y a los que ya se considera que llegaron.
const FRENTE_A_LA_PUERTA := 2.5
const LLEGO := 8.0
## Metros de la esquina de la casa a los que se pone quien cubre.
const ESQUINA := 2.0
## Lo que esperan sin pelea antes de seguir con quien haya, por paso.
const ESPERAS: Array[int] = [40, 8, 30, 3]
## Y aunque haya pelea: un tiroteo de lejos no los detiene para siempre.
const TOPE := 90
## Lo que le tiran de lejos a quien está en la casa antes de asaltarla.
const ABLANDAR := 5
const TICKS_BAJO_FUEGO := 2 * Simulacion.TICKS_POR_SEGUNDO
const MALHERIDO := 0.4


## A quién se le puede mandar patrullar: a quien pelea de frente o cura.
static func puede(datos: DatosUnidad) -> bool:
	return datos.arma.alcance > 0.0 and not datos.arma.indirecta and not Acarreo.es_camion(datos) \
		and not Transporte.es_transporte(datos)


static func miembros(sim: Simulacion, patrulla: Patrulla) -> Array[Unidad]:
	return sim.unidades.filter(func(u: Unidad) -> bool: return u.patrulla == patrulla.id)


## Las casas en pie de la zona.
static func casas_de(sim: Simulacion, centro: Vector2, radio: float) -> Array[Casa]:
	return sim.casas.filter(func(c: Casa) -> bool:
		return c.vida > 0.0 and c.cupo() > 0 and c.centro().distance_to(centro) <= radio)


## Qué hace su equipo, para mostrarlo.
static func texto(sim: Simulacion, unidad: Unidad) -> String:
	var patrulla := sim.patrulla(unidad.patrulla)
	var equipo: Dictionary = patrulla.equipos.get(unidad.equipo, {}) if patrulla else {}
	if equipo.is_empty() or equipo.parada == 0:
		return "espera a los demás"
	if equipo.parada > 0:
		return "recorre la zona"
	match equipo.paso:
		Paso.ACERCARSE:
			return "va a la siguiente casa"
		Paso.REGISTRAR:
			return "registra la casa" if unidad.dentro else "cubre a su equipo"
	return "va a entrar" if equipo.entran.has(unidad.id) else "cubre a su equipo"


func avanzar(sim: Simulacion) -> void:
	if sim.patrullas.is_empty() or sim.tick % TICKS_ENTRE_DECISIONES != 0:
		return
	for patrulla in sim.patrullas:
		var suyos := miembros(sim, patrulla)
		_organizar(patrulla, suyos)
		for numero: int in patrulla.equipos.keys():
			_mover(sim, patrulla, numero, suyos.filter(func(u: Unidad) -> bool: return u.equipo == numero))
	sim.patrullas = sim.patrullas.filter(func(p: Patrulla) -> bool: return _sigue(sim, p))


## Mientras quede alguien, aunque esté herido o la tenga pendiente.
func _sigue(sim: Simulacion, patrulla: Patrulla) -> bool:
	return (sim.unidades + sim.heridos).any(func(u: Unidad) -> bool:
		return u.patrulla == patrulla.id or u.pendientes.any(func(t: Tarea) -> bool:
			return t.tipo == Orden.Tipo.PATRULLAR and t.objetivo == patrulla.id))


## Reparte a los nuevos en equipos y junta a quien se quedó solo con otro equipo.
func _organizar(patrulla: Patrulla, suyos: Array[Unidad]) -> void:
	var cuantos := {}
	for unidad in suyos:
		if patrulla.equipos.has(unidad.equipo):
			cuantos[unidad.equipo] = cuantos.get(unidad.equipo, 0) + 1
	for numero: int in patrulla.equipos.keys():
		if cuantos.get(numero, 0) == 0:
			patrulla.equipos.erase(numero)
	var nuevos: Array[Unidad] = []
	for unidad in suyos:
		if not patrulla.equipos.has(unidad.equipo) or (cuantos[unidad.equipo] == 1 and suyos.size() > 1):
			nuevos.append(unidad)
	if nuevos.is_empty():
		return
	if nuevos.size() < POR_EQUIPO:
		# Pocos: cada uno al equipo más chico que no sea el suyo de uno solo.
		var quedan: Array[Unidad] = []
		for unidad in nuevos:
			var mejor := 0
			for numero: int in patrulla.equipos:
				if numero != unidad.equipo and cuantos.get(numero, 0) < EQUIPO_MAXIMO and cuantos.get(numero, 0) > 0 \
						and (mejor == 0 or cuantos[numero] < cuantos[mejor]):
					mejor = numero
			if mejor == 0:
				quedan.append(unidad)
				continue
			cuantos[unidad.equipo] = cuantos.get(unidad.equipo, 1) - 1
			if cuantos[unidad.equipo] <= 0:
				patrulla.equipos.erase(unidad.equipo)
			unidad.equipo = mejor
			cuantos[mejor] += 1
		nuevos = quedan.filter(func(u: Unidad) -> bool: return not patrulla.equipos.has(u.equipo))
		if nuevos.is_empty():
			return
	# De un lado a otro, para que cada equipo empiece junto. Los vehículos se reparten.
	nuevos.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		if a.datos.es_vehiculo != b.datos.es_vehiculo:
			return b.datos.es_vehiculo
		var de_a := a.posicion.x + a.posicion.y
		var de_b := b.posicion.x + b.posicion.y
		return a.id < b.id if de_a == de_b else de_a < de_b)
	var a_pie := nuevos.filter(func(u: Unidad) -> bool: return not u.datos.es_vehiculo).size()
	var equipos := maxi(1, roundi(float(a_pie) / POR_EQUIPO))
	for i in nuevos.size():
		var lugar := i * equipos / a_pie if i < a_pie else i % equipos
		nuevos[i].equipo = patrulla.siguiente_equipo + lugar
	for i in equipos:
		patrulla.equipos[patrulla.siguiente_equipo + i] = {
			parada = 0, paso = Paso.ACERCARSE, desde = 0, tope = 0, entran = PackedInt32Array()}
	patrulla.siguiente_equipo += equipos


## Los que pueden recibir otra tarea: no carga a nadie ni atiende a un herido.
static func _disponibles(equipo: Array) -> Array[Unidad]:
	var libres: Array[Unidad] = []
	for unidad: Unidad in equipo:
		if unidad.arrastra == 0 and unidad.va_por == 0 and unidad.atiende == 0 \
				and unidad.iniciativa != Iniciativa.SE_REPLIEGA:
			libres.append(unidad)
	return libres


static func _pelean(sim: Simulacion, equipo: Array[Unidad]) -> bool:
	return equipo.any(func(u: Unidad) -> bool:
		return sim.unidad(u.objetivo) != null or sim.tick - u.bajo_fuego_en <= TICKS_BAJO_FUEGO)


func _mover(sim: Simulacion, patrulla: Patrulla, numero: int, todos: Array) -> void:
	var estado: Dictionary = patrulla.equipos[numero]
	var equipo := _disponibles(todos)
	if equipo.is_empty():
		return
	if estado.parada == 0:
		_tomar_parada(sim, patrulla, numero, equipo)
		return
	var casa: Casa = sim.casa(estado.parada) if estado.parada < 0 else null
	if casa and casa.vida <= 0.0:
		_dar_por_revisada(sim, patrulla, estado, null)
		return
	var pelean := _pelean(sim, equipo)
	if pelean:
		estado.desde += TICKS_ENTRE_DECISIONES
	var se_acabo: bool = sim.tick >= estado.tope \
		or sim.tick - estado.desde >= ESPERAS[estado.paso] * Simulacion.TICKS_POR_SEGUNDO
	if casa and estado.paso in [Paso.ACERCARSE, Paso.CUBRIR] and _toca_asaltar(sim, estado, casa, equipo):
		# De lejos la pared lo protege: unos lo fijan y los otros van a la puerta.
		_escoger(estado, casa, equipo)
		_entrar(sim, estado, casa, equipo)
		return
	match estado.paso:
		Paso.ACERCARSE:
			var falta := equipo.any(func(u: Unidad) -> bool: return u.tarea != null)
			if falta and not se_acabo:
				return
			if casa == null:
				_empezar_paso(sim, estado, Paso.REGISTRAR)
				return
			var llegaron := equipo.filter(func(u: Unidad) -> bool:
				return casa.fachada(u.posicion).distance_to(u.posicion) <= LLEGO)
			if llegaron.is_empty() or _es_de_otros(sim, casa, todos):
				_dar_por_revisada(sim, patrulla, estado, null)
			else:
				_cubrir(sim, estado, casa, equipo)
		Paso.CUBRIR:
			var en_camino := equipo.any(func(u: Unidad) -> bool:
				return u.tarea != null and not estado.entran.has(u.id))
			if not en_camino or se_acabo:
				_entrar(sim, estado, casa, equipo)
		Paso.ENTRAR:
			_revisar_entrada(sim, patrulla, estado, casa, equipo, se_acabo)
		Paso.REGISTRAR:
			if se_acabo:
				_dar_por_revisada(sim, patrulla, estado, casa)


func _empezar_paso(sim: Simulacion, estado: Dictionary, paso: Paso) -> void:
	estado.paso = paso
	estado.desde = sim.tick
	estado.tope = sim.tick + TOPE * Simulacion.TICKS_POR_SEGUNDO


## La parada libre más próxima. Cuando no queda ninguna, la zona está limpia y vuelven a empezar.
func _tomar_parada(sim: Simulacion, patrulla: Patrulla, numero: int, equipo: Array[Unidad]) -> void:
	var guia := equipo[0]
	var ocupadas := {}
	for otro: int in patrulla.equipos:
		if patrulla.equipos[otro].parada:
			ocupadas[patrulla.equipos[otro].parada] = true
	var zona := sim.rutas.zona(Vector2i(guia.posicion.floor()))
	var elegida := 0
	var lugar := Vector2.INF
	var casas := casas_de(sim, patrulla.centro, patrulla.radio)
	if not equipo.any(func(u: Unidad) -> bool: return Guarnicion.puede_entrar(u.datos) and not u.datos.sana):
		# Sin nadie que pueda entrar, solo recorren la zona.
		casas.clear()
	for casa in casas:
		if ocupadas.has(casa.id) or patrulla.revisadas.has(casa.id):
			continue
		var puerta := sim.guarnicion.puerta(sim, casa, guia)
		if sim.rutas.zona(Vector2i(puerta.floor())) == zona \
				and puerta.distance_squared_to(guia.posicion) < lugar.distance_squared_to(guia.posicion):
			elegida = casa.id
			lugar = puerta
	if elegida:
		lugar += sim.casa(elegida).centro().direction_to(lugar) * FRENTE_A_LA_PUERTA
	elif casas.size() < POCAS_CASAS:
		for i in PUNTOS:
			var punto := patrulla.centro + Vector2.from_angle(TAU * i / PUNTOS) * patrulla.radio * LEJANIA_PUNTOS
			if not ocupadas.has(i + 1) and not patrulla.revisadas.has(i + 1) \
					and sim.mapa.contiene(Vector2i(punto.floor())) \
					and punto.distance_squared_to(guia.posicion) < lugar.distance_squared_to(guia.posicion):
				elegida = i + 1
				lugar = punto
	if elegida == 0:
		if ocupadas.is_empty() and not patrulla.revisadas.is_empty():
			_cerrar_vuelta(sim, patrulla)
		return
	var estado: Dictionary = patrulla.equipos[numero]
	estado.parada = elegida
	estado.entran = PackedInt32Array()
	_empezar_paso(sim, estado, Paso.ACERCARSE)
	_avanzar_a(sim, equipo, lugar)


func _cerrar_vuelta(sim: Simulacion, patrulla: Patrulla) -> void:
	if patrulla.vueltas == 0:
		sim.anotar({tipo = Simulacion.Evento.ZONA_LIMPIA, bando = patrulla.bando, casas = patrulla.limpias})
	patrulla.vueltas += 1
	patrulla.limpias = 0
	patrulla.revisadas.clear()


## "casa" es null si no llegaron a registrarla: esta vuelta ya no lo intentan.
func _dar_por_revisada(sim: Simulacion, patrulla: Patrulla, estado: Dictionary, casa: Casa) -> void:
	patrulla.revisadas.append(estado.parada)
	estado.parada = 0
	if casa:
		patrulla.limpias += 1
		sim.anotar({tipo = Simulacion.Evento.CASA_LIMPIA, bando = patrulla.bando, casa = casa.id})


func _avanzar_a(sim: Simulacion, quienes: Array[Unidad], lugar: Vector2) -> void:
	var destinos := Formacion.repartir(quienes, lugar, sim.rutas, sim.rutas_vehiculo,
		sim._celdas_reservadas(quienes), sim.rutas_tanque)
	for unidad in quienes:
		if destinos.has(unidad.id):
			sim.asignar(unidad, Tarea.new(Orden.Tipo.AVANZAR, destinos[unidad.id]), false)


## Si ya la ocupan otros de su bando, no hay nada que registrar.
func _es_de_otros(sim: Simulacion, casa: Casa, equipo: Array) -> bool:
	return Guarnicion.ocupantes(sim, casa).any(func(u: Unidad) -> bool:
		return u.bando == equipo[0].bando and not equipo.has(u))


## Si ya saben que hay un enemigo en esa casa y llevan un momento tirándole.
func _toca_asaltar(sim: Simulacion, estado: Dictionary, casa: Casa, equipo: Array[Unidad]) -> bool:
	var empezo: int = estado.tope - TOPE * Simulacion.TICKS_POR_SEGUNDO
	if sim.tick - empezo < ABLANDAR * Simulacion.TICKS_POR_SEGUNDO:
		return false
	for rival in Guarnicion.ocupantes(sim, casa):
		if rival.bando != equipo[0].bando and sim.es_visible(rival) \
				and equipo.any(func(u: Unidad) -> bool: return u.objetivo == rival.id):
			return true
	return false


## La mitad que va a entrar: los sanos más próximos a la casa.
func _escoger(estado: Dictionary, casa: Casa, equipo: Array[Unidad]) -> void:
	var pueden := equipo.filter(func(u: Unidad) -> bool:
		return Guarnicion.puede_entrar(u.datos) and not u.datos.sana)
	pueden.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		# Los malheridos cubren si hay quien entre por ellos.
		var mal_a := a.vida <= a.datos.vida * MALHERIDO
		var mal_b := b.vida <= b.datos.vida * MALHERIDO
		if mal_a != mal_b:
			return mal_b
		var de_a := casa.fachada(a.posicion).distance_squared_to(a.posicion)
		var de_b := casa.fachada(b.posicion).distance_squared_to(b.posicion)
		return a.id < b.id if de_a == de_b else de_a < de_b)
	var cuantos := mini(ceili(pueden.size() / 2.0), mini(ENTRAN_MAXIMO, casa.cupo()))
	var entran: PackedInt32Array = []
	for unidad: Unidad in pueden.slice(0, cuantos):
		entran.append(unidad.id)
	estado.entran = entran


## Manda a los que no entran a dos esquinas opuestas: entre las dos ven las cuatro caras.
func _cubrir(sim: Simulacion, estado: Dictionary, casa: Casa, equipo: Array[Unidad]) -> void:
	_escoger(estado, casa, equipo)
	_empezar_paso(sim, estado, Paso.CUBRIR)
	var marco := Rect2(casa.zona).grow(ESQUINA)
	var esquinas: PackedVector2Array = [marco.position, Vector2(marco.end.x, marco.position.y),
		marco.end, Vector2(marco.position.x, marco.end.y)]
	var primera := 0
	for i in 4:
		if esquinas[i].distance_squared_to(equipo[0].posicion) < esquinas[primera].distance_squared_to(equipo[0].posicion):
			primera = i
	var grupos: Array[Array] = [[], []]
	var puesto := 0
	for unidad in equipo:
		if not estado.entran.has(unidad.id):
			grupos[puesto % 2].append(unidad)
			puesto += 1
	for i in 2:
		var van: Array[Unidad] = []
		van.assign(grupos[i])
		if not van.is_empty():
			_avanzar_a(sim, van, esquinas[(primera + 2 * i) % 4])


func _entrar(sim: Simulacion, estado: Dictionary, casa: Casa, equipo: Array[Unidad]) -> void:
	_empezar_paso(sim, estado, Paso.ENTRAR)
	var van: Array[Unidad] = []
	for unidad in equipo:
		if estado.entran.has(unidad.id):
			van.append(unidad)
	if not van.is_empty():
		sim.guarnicion.mandar(sim, van, casa, false)


func _revisar_entrada(sim: Simulacion, patrulla: Patrulla, estado: Dictionary, casa: Casa,
		equipo: Array[Unidad], se_acabo: bool) -> void:
	if equipo.any(func(u: Unidad) -> bool: return u.dentro == casa.id):
		_empezar_paso(sim, estado, Paso.REGISTRAR)
		return
	if sim.tick >= estado.tope:
		_dar_por_revisada(sim, patrulla, estado, null)
		return
	var hay := Guarnicion.ocupantes(sim, casa)
	var van := equipo.filter(func(u: Unidad) -> bool: return Guarnicion._va_a(u, casa))
	if not hay.is_empty() and hay[0].bando != patrulla.bando:
		# Hay enemigos dentro: los que cubrían, y no tienen a quién tirarle, también asaltan.
		var refuerzo: Array[Unidad] = []
		for unidad in equipo:
			if Guarnicion.puede_entrar(unidad.datos) and not unidad.datos.sana and not van.has(unidad) \
					and (van.is_empty() or sim.unidad(unidad.objetivo) == null):
				refuerzo.append(unidad)
		if not refuerzo.is_empty():
			sim.guarnicion.mandar(sim, refuerzo, casa, false)
	elif van.is_empty() or se_acabo:
		if se_acabo:
			_dar_por_revisada(sim, patrulla, estado, null)
		else:
			# Cayeron los que iban a entrar: se escoge a otros.
			_cubrir(sim, estado, casa, equipo)
			if estado.entran.is_empty():
				_dar_por_revisada(sim, patrulla, estado, null)
