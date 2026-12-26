class_name GeneradorMapas
extends RefCounted
## Traza un mapa nuevo a partir de un número. El mismo número da siempre el mismo mapa.
##
## Todo se dibuja por pares, girado 180 grados: los dos bandos reciben lo mismo.
## Antes de entregarlo se comprueba que se llegue a todo; si no, se traza otro.

const LADO := 128
const CENTRO := Vector2(LADO, LADO) / 2.0
const INTENTOS := 40
const NUMERO_MAXIMO := 999999

const CAMINO := "="
const PUENTE := "P"
const AGUA := "~"
const SUELO := "."
const CASA := "B"
const ARBOL := "T"
const BAJO := "+"
const ALTO := "#"

## El Puesto de Mando mide esto y va a este lado de donde empiezan los soldados.
const PUESTO := Vector2i(5, 5)
const JUNTO_AL_INICIO := Vector2i(-10, -2)
## Metros sin nada alrededor de una base y de un punto de suministro.
const DESPEJE_BASE := 15.0
const DESPEJE_PUNTO := 6.0
## Metros del río a cualquier base, como mínimo.
const RIO_LEJOS := 24.0
const CON_RIO := 0.65
const MEDIO_CAMINO := 2.2
const MEDIO_PUENTE := 2.7
## Metros libres entre casas, y entre un muro y lo demás: pasa un tanque.
const ENTRE_CASAS := 4
const ENTRE_MUROS := 4
const CANDIDATAS := 1500
## Celdas que se pueden rellenar con árboles por haber quedado encerradas.
const ENCERRADAS_MAXIMAS := 120
## Parte del mapa donde cabría un vehículo sin poder llegar a su base.
const APARTADO := 0.004

const LUGARES: PackedStringArray = ["San Isidro", "Santa Rita", "El Mezquite", "Los Fresnos", "La Noria", "San Telmo",
	"Las Palomas", "El Refugio", "Agua Zarca", "Tres Cruces", "La Herradura", "Santa Clara", "El Nogal", "San Lázaro"]
const CON_AGUA: PackedStringArray = ["del Río", "del Vado", "de la Ribera", "del Puente"]
const SIN_AGUA: PackedStringArray = ["del Llano", "del Monte", "de la Sierra", "del Camino"]
const VEGETACION: Array[PackedStringArray] = [
	["arbol_pino", "arbol_pino", "arbol_pino", "arbol_roble", "arbol_quemado"],
	["arbol_roble", "arbol_roble", "arbol_alamo", "arbol_jacaranda", "arbol_pino"],
	["palmera", "palmera", "arbol_roble", "arbol_jacaranda"],
]

var _azar := RandomNumberGenerator.new()
var _celdas: PackedStringArray = []
## Donde no se pone nada: caminos, agua, bases y puntos.
var _reservado: PackedByteArray = []
var _inicio: Vector2
var _puntos: PackedVector2Array = []
var _calles: PackedVector2Array = []
var _rejilla := AStarGrid2D.new()
var _casas := 0
var _bodegas := 0


## Devuelve null solo si ningún intento sirvió; prueba_generador.gd vigila que no pase.
static func crear(numero: int) -> DatosMapa:
	for intento in INTENTOS:
		var datos := GeneradorMapas.new()._trazar(numero, intento)
		if datos and sirve(datos):
			return datos
	return null


## Si caben las bases y todo se alcanza, a pie y en vehículo.
static func sirve(datos: DatosMapa) -> bool:
	if not MapaSim.problemas_de(datos).is_empty():
		return false
	var mapa := MapaSim.desde_datos(datos)
	var pie := BuscadorRutas.new(mapa)
	var sim := Simulacion.new(mapa)
	for rutas: BuscadorRutas in [pie, sim.rutas_vehiculo]:
		var base := rutas.zona(mapa.inicio_jugador)
		if base == 0 or rutas.zona(mapa.inicio_enemigo) != base:
			return false
		for punto in datos.puntos_suministro:
			if rutas.zona(Vector2i(punto)) != base:
				return false
	var apartadas := 0
	for y in LADO:
		for x in LADO:
			var celda := Vector2i(x, y)
			if mapa.es_transitable(celda) and pie.zona(celda) != pie.zona(mapa.inicio_jugador):
				return false
			var suya := sim.rutas_vehiculo.zona(celda)
			apartadas += int(suya != 0 and suya != sim.rutas_vehiculo.zona(mapa.inicio_jugador))
	return apartadas <= APARTADO * LADO * LADO


func _trazar(numero: int, intento: int) -> DatosMapa:
	_azar.seed = hash([numero, intento])
	_celdas.resize(LADO * LADO)
	_celdas.fill(SUELO)
	_reservado.resize(LADO * LADO)
	_inicio = Vector2(_azar.randi_range(17, 26), _azar.randi_range(62, 110))
	var puesto := Vector2i(_inicio) + JUNTO_AL_INICIO
	var hacia := (CENTRO - _inicio).normalized()
	var con_rio := _azar.randf() < CON_RIO
	var pasos: Array[Dictionary] = []
	if con_rio:
		pasos = _trazar_rio(hacia)
		if pasos.is_empty():
			return null
	if not _elegir_puntos(hacia):
		return null
	_trazar_caminos(pasos)
	_reservar(_inicio, DESPEJE_BASE)
	_reservar(Vector2(puesto) + Vector2(PUESTO) / 2.0, DESPEJE_BASE - 4.0)
	for punto in _puntos:
		_reservar(punto, DESPEJE_PUNTO)
	_poner_casas()
	_poner_muros()
	_poner_arboles()
	if not _rellenar_encerradas():
		return null
	var datos := DatosMapa.new()
	datos.numero = numero
	datos.inicio_jugador = Vector2i(_inicio)
	datos.inicio_enemigo = Vector2i(LADO - 1, LADO - 1) - datos.inicio_jugador
	datos.puesto_jugador = puesto
	datos.puesto_enemigo = Vector2i(LADO, LADO) - puesto - PUESTO
	for punto in _puntos:
		datos.puntos_suministro.append(punto)
		datos.puntos_suministro.append(Vector2(LADO, LADO) - punto)
	datos.arboles = VEGETACION[_azar.randi() % VEGETACION.size()]
	var apellidos := CON_AGUA if con_rio else SIN_AGUA
	datos.nombre = "%s %s" % [LUGARES[_azar.randi() % LUGARES.size()], apellidos[_azar.randi() % apellidos.size()]]
	datos.descripcion = "%s. %d casas%s." % ["Un río que se cruza por tres puentes" if con_rio else "Campo abierto, sin río",
		_casas, " y %d bodegas" % _bodegas if _bodegas else ""]
	for y in LADO:
		datos.filas.append("".join(_celdas.slice(y * LADO, (y + 1) * LADO)))
	return datos


func _dentro(celda: Vector2i) -> bool:
	return celda.x >= 0 and celda.y >= 0 and celda.x < LADO and celda.y < LADO


func _ver(celda: Vector2i) -> String:
	return _celdas[celda.y * LADO + celda.x]


## Escribe la celda y su pareja del otro lado.
func _poner(celda: Vector2i, que: String) -> void:
	if _dentro(celda):
		var lugar := celda.y * LADO + celda.x
		_celdas[lugar] = que
		_celdas[_celdas.size() - 1 - lugar] = que


func _disco(centro: Vector2, radio: float) -> Array[Vector2i]:
	var celdas: Array[Vector2i] = []
	for y in range(floori(centro.y - radio), ceili(centro.y + radio) + 1):
		for x in range(floori(centro.x - radio), ceili(centro.x + radio) + 1):
			if _dentro(Vector2i(x, y)) and Vector2(x + 0.5, y + 0.5).distance_to(centro) <= radio:
				celdas.append(Vector2i(x, y))
	return celdas


func _reservar(centro: Vector2, radio: float) -> void:
	for celda in _disco(centro, radio):
		var lugar := celda.y * LADO + celda.x
		_reservado[lugar] = 1
		_reservado[_reservado.size() - 1 - lugar] = 1


## Nace en el centro y serpentea hasta el borde; la otra mitad es la misma, girada.
## Devuelve por dónde se cruza: {lugar, normal, medio}. Vacío si pasa junto a una base.
func _trazar_rio(hacia: Vector2) -> Array[Dictionary]:
	var rumbo := hacia.orthogonal().rotated(_azar.randf_range(-0.4, 0.4))
	var lado := rumbo.orthogonal()
	if lado.dot(hacia) < 0.0:
		lado = -lado
	var medio := _azar.randf_range(2.6, 4.6)
	var vaiven := _azar.randf_range(3.0, 11.0)
	var ritmo := _azar.randf_range(0.04, 0.09)
	var fase := _azar.randf() * TAU
	var curso: PackedVector2Array = []
	for paso in LADO:
		var lugar := CENTRO + rumbo * paso + lado * vaiven * (sin(paso * ritmo + fase) - sin(fase))
		if minf(lugar.distance_to(_inicio), lugar.distance_to(Vector2(LADO, LADO) - _inicio)) < RIO_LEJOS + medio:
			return []
		curso.append(lugar)
	for lugar in curso:
		for celda in _disco(lugar, medio):
			_poner(celda, AGUA)
		_reservar(lugar, medio + 1.0)
	var pasos: Array[Dictionary] = []
	for donde: int in [0, _azar.randi_range(28, 44)]:
		var lugar := curso[donde]
		if not Rect2(12, 12, LADO - 24, LADO - 24).has_point(lugar):
			return []
		var normal := (curso[donde + 1] - curso[maxi(donde - 1, 0)]).normalized().orthogonal()
		pasos.append({lugar = lugar, normal = normal if normal.dot(hacia) > 0.0 else -normal, medio = medio})
	return pasos


## Uno cerca de la base y otro hacia un costado, donde se disputa.
func _elegir_puntos(hacia: Vector2) -> bool:
	var cerca := _buscar_punto(func() -> Vector2:
		return _inicio + hacia.rotated(_azar.randf_range(-0.7, 0.7)) * _azar.randf_range(24.0, 34.0))
	if cerca == Vector2.INF:
		return false
	_puntos.append(cerca)
	var costado := _buscar_punto(func() -> Vector2:
		var a_un_lado := hacia.orthogonal() * (1.0 if _azar.randf() < 0.5 else -1.0)
		return CENTRO + a_un_lado.rotated(_azar.randf_range(-0.6, 0.6)) * _azar.randf_range(26.0, 50.0))
	if costado == Vector2.INF:
		return false
	_puntos.append(costado)
	return true


func _buscar_punto(proponer: Callable) -> Vector2:
	for i in 80:
		var lugar: Vector2 = proponer.call()
		lugar = lugar.floor() + Vector2(0.5, 0.5)
		if not Rect2(11, 11, LADO - 22, LADO - 22).has_point(lugar) or lugar.distance_to(_inicio) < 22.0 \
				or lugar.distance_to(Vector2(LADO, LADO) - _inicio) < 22.0 or lugar.distance_to(CENTRO) < 13.0:
			continue
		var libre := _disco(lugar, DESPEJE_PUNTO + 1.0).all(func(c: Vector2i) -> bool: return _ver(c) != AGUA)
		for otro in _puntos:
			libre = libre and lugar.distance_to(otro) >= 26.0 and lugar.distance_to(Vector2(LADO, LADO) - otro) >= 26.0
		if libre:
			return lugar
	return Vector2.INF


func _trazar_caminos(pasos: Array[Dictionary]) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = _azar.randi()
	ruido.frequency = 0.05
	_rejilla.region = Rect2i(0, 0, LADO, LADO)
	_rejilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_rejilla.update()
	for y in LADO:
		for x in LADO:
			# Rodean lomas que no se ven: así no salen rectos.
			_rejilla.set_point_weight_scale(Vector2i(x, y), 2.5 + 2.0 * ruido.get_noise_2d(x, y))
			_rejilla.set_point_solid(Vector2i(x, y), _ver(Vector2i(x, y)) == AGUA
				or mini(mini(x, y), LADO - 1 - maxi(x, y)) < 4)
	var metas: PackedVector2Array = []
	for paso in pasos:
		var largo: float = paso.medio + 5.0
		var desde: Vector2 = paso.lugar - paso.normal * largo
		var hasta: Vector2 = paso.lugar + paso.normal * largo
		for i in ceili(largo * 4.0) + 1:
			for celda in _disco(desde.move_toward(hasta, i * 0.5), MEDIO_PUENTE):
				_poner(celda, PUENTE if _ver(celda) in [AGUA, PUENTE] else CAMINO)
		_reservar(desde, MEDIO_PUENTE + 1.0)
		_reservar(hasta, MEDIO_PUENTE + 1.0)
		# Del lado propio quedan este extremo y la pareja del otro.
		metas.append(desde)
		if paso.lugar != CENTRO:
			metas.append(Vector2(LADO, LADO) - hasta)
	if pasos.is_empty():
		metas.append(CENTRO)
	_unir(_inicio, metas[0])
	_unir(_inicio, _puntos[0])
	for i in range(1, metas.size()):
		_unir(_puntos[0], metas[i])
	# El del costado puede estar en cualquiera de las dos orillas.
	var cerca := _inicio
	for meta in metas:
		for extremo: Vector2 in [meta, Vector2(LADO, LADO) - meta]:
			if _camino(_puntos[1], extremo).size() > 0 \
					and (cerca == _inicio or extremo.distance_to(_puntos[1]) < cerca.distance_to(_puntos[1])):
				cerca = extremo
	_unir(_puntos[1], cerca)


func _camino(desde: Vector2, hasta: Vector2) -> Array[Vector2i]:
	return _rejilla.get_id_path(Vector2i(desde), Vector2i(hasta))


func _unir(desde: Vector2, hasta: Vector2) -> void:
	for celda in _camino(desde, hasta):
		var lugar := Vector2(celda) + Vector2(0.5, 0.5)
		_calles.append(lugar)
		_reservar(lugar, MEDIO_CAMINO + 1.0)
		for otra in _disco(lugar, MEDIO_CAMINO):
			if _ver(otra) == SUELO:
				_poner(otra, CAMINO)
		# El siguiente camino prefiere seguir por este.
		_rejilla.set_point_weight_scale(celda, 1.0)


## Si ahí no hay nada reservado ni otro obstáculo a menos de "margen".
func _cabe(zona: Rect2i, margen: int) -> bool:
	var pareja := Rect2i(Vector2i(LADO, LADO) - zona.end, zona.size)
	if not Rect2i(3, 3, LADO - 6, LADO - 6).encloses(zona) or pareja.intersects(zona.grow(margen)):
		return false
	var amplia := zona.grow(margen)
	for y in range(maxi(amplia.position.y, 0), mini(amplia.end.y, LADO)):
		for x in range(maxi(amplia.position.x, 0), mini(amplia.end.x, LADO)):
			var celda := Vector2i(x, y)
			if _ver(celda) in [CASA, ALTO, BAJO, ARBOL] or (zona.has_point(celda) and _reservado[y * LADO + x]):
				return false
	return true


func _llenar(zona: Rect2i, que: String) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			_poner(Vector2i(x, y), que)


## Junto a los caminos, y casi todas alrededor de dos o tres barrios.
func _poner_casas() -> void:
	var barrios: PackedVector2Array = [_puntos[0], _puntos[1]]
	if _azar.randf() < 0.7:
		barrios.append(CENTRO)
	var pares := _azar.randi_range(15, 28)
	for i in CANDIDATAS:
		if pares == 0:
			return
		var junto := _calles[_azar.randi() % _calles.size()]
		var en_barrio := Array(barrios).any(func(b: Vector2) -> bool: return b.distance_to(junto) < 24.0)
		if not en_barrio and _azar.randf() < 0.85:
			continue
		var tamano := Vector2i(_azar.randi_range(6, 9), _azar.randi_range(6, 9))
		var bodega := _bodegas < 4 and _azar.randf() < 0.05
		if bodega:
			tamano = Vector2i(_azar.randi_range(10, 13), _azar.randi_range(10, 12))
		var centro := junto + Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(6.0, 12.0)
		var zona := Rect2i(Vector2i(centro) - tamano / 2, tamano)
		if _cabe(zona, ENTRE_CASAS):
			_llenar(zona, CASA)
			pares -= 1
			if bodega:
				_bodegas += 2
			else:
				_casas += 2


func _poner_muros() -> void:
	var pares := _azar.randi_range(16, 26)
	for i in CANDIDATAS:
		if pares == 0:
			return
		var largo := _azar.randi_range(4, 8)
		var tamano := Vector2i(largo, 1) if _azar.randf() < 0.5 else Vector2i(1, largo)
		var zona := Rect2i(Vector2i(_azar.randi_range(4, LADO - 12), _azar.randi_range(4, LADO - 12)), tamano)
		if _cabe(zona, ENTRE_MUROS):
			_llenar(zona, BAJO if _azar.randf() < 0.6 else ALTO)
			pares -= 1


func _poner_arboles() -> void:
	for i in _azar.randi_range(5, 10):
		var centro := Vector2(_azar.randf_range(4, LADO - 4), _azar.randf_range(4, LADO - 4))
		for celda in _disco(centro, _azar.randf_range(5.0, 11.0)):
			if _azar.randf() < 0.28:
				_plantar(celda)
	for i in _azar.randi_range(50, 110):
		_plantar(Vector2i(_azar.randi_range(1, LADO - 2), _azar.randi_range(1, LADO - 2)))


## Lejos de casas y muros: entre un árbol y una pared se atoraría un vehículo.
func _plantar(celda: Vector2i) -> void:
	if _reservado[celda.y * LADO + celda.x] or _ver(celda) != SUELO:
		return
	for y in range(-3, 4):
		for x in range(-3, 4):
			var otra := celda + Vector2i(x, y)
			if _dentro(otra) and _ver(otra) in [CASA, ALTO, BAJO]:
				return
	_poner(celda, ARBOL)


## Lo que quedó sin salida se vuelve arboleda. Devuelve si era poco.
func _rellenar_encerradas() -> bool:
	var alcanzadas: PackedByteArray = []
	alcanzadas.resize(LADO * LADO)
	var frente: Array[Vector2i] = [Vector2i(_inicio)]
	alcanzadas[frente[0].y * LADO + frente[0].x] = 1
	while not frente.is_empty():
		var celda: Vector2i = frente.pop_back()
		for lado in MapaSim.LADOS:
			var otra := celda + lado
			if _dentro(otra) and alcanzadas[otra.y * LADO + otra.x] == 0 and _ver(otra) in [SUELO, CAMINO, PUENTE]:
				alcanzadas[otra.y * LADO + otra.x] = 1
				frente.append(otra)
	var rellenas := 0
	for y in LADO:
		for x in LADO:
			var celda := Vector2i(x, y)
			if alcanzadas[y * LADO + x] == 0 and _ver(celda) in [SUELO, CAMINO, PUENTE]:
				_celdas[y * LADO + x] = ARBOL
				rellenas += 1
	return rellenas <= ENCERRADAS_MAXIMAS
