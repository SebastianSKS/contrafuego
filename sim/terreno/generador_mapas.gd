class_name GeneradorMapas
extends RefCounted
## Traza un mapa nuevo a partir de un número. El mismo número da siempre el mismo mapa.
##
## Todo se dibuja por pares, girado 180 grados: los dos bandos reciben lo mismo.
## Antes de entregarlo se comprueba que se llegue a todo; si no, se traza otro.

const LADO := 256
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
const ESTORBO := "X"

## El Puesto de Mando mide esto y va a este lado de donde empiezan los soldados.
const PUESTO := Vector2i(5, 5)
const JUNTO_AL_INICIO := Vector2i(-10, -2)
## Metros sin nada alrededor de una base y de un punto de suministro.
const DESPEJE_BASE := 15.0
const DESPEJE_PUNTO := 6.0
## Metros del río a cualquier base, como mínimo.
const RIO_LEJOS := 40.0
const CON_RIO := 0.65
const MEDIO_CAMINO := 2.2
const MEDIO_PUENTE := 2.7
## Metros libres entre casas: pasa un tanque.
const ENTRE_CASAS := 4
## De una calle del pueblo a la siguiente: caben dos filas de casas y el patio.
const ENTRE_CALLES := 34.0
const CANDIDATAS := 1500
## Celdas que se pueden rellenar con árboles por haber quedado encerradas.
const ENCERRADAS_MAXIMAS := 300
## Parte del mapa donde cabría un vehículo sin poder llegar a su base.
const APARTADO := 0.004

const LUGARES: PackedStringArray = ["San Isidro", "Santa Rita", "El Mezquite", "Los Fresnos", "La Noria", "San Telmo",
	"Las Palomas", "El Refugio", "Agua Zarca", "Tres Cruces", "La Herradura", "Santa Clara", "El Nogal", "San Lázaro"]
const CON_AGUA: PackedStringArray = ["del Río", "del Vado", "de la Ribera", "del Puente"]
const SIN_AGUA: PackedStringArray = ["del Llano", "del Monte", "de la Sierra", "del Camino"]
const VEGETACION: Array[PackedStringArray] = [
	["arbol_pino", "arbol_pino", "arbol_pino", "arbol_seco", "arbol_quemado", "arbol_partido"],
	["arbol_ralo", "arbol_ralo", "arbol_seco", "arbol_seco", "arbol_alamo", "arbol_quemado"],
	["palmera", "palmera", "arbol_seco", "arbol_partido"],
]
## Solo cambian cómo se ve.
const CLIMAS: Array[DatosClima] = [preload("res://datos/climas/nublado.tres"), preload("res://datos/climas/humareda.tres"),
	preload("res://datos/climas/llovizna.tres"), preload("res://datos/climas/neblina.tres")]

var _azar := RandomNumberGenerator.new()
var _celdas: PackedStringArray = []
## Donde no se pone nada: caminos, agua, bases y puntos.
var _reservado: PackedByteArray = []
var _inicio: Vector2
var _puntos: PackedVector2Array = []
var _calles: PackedVector2Array = []
var _rejilla := AStarGrid2D.new()
## De cada calle de pueblo: si va a lo ancho y por dónde pasa.
var _frentes: Array[Array] = []
var _riberas: PackedVector2Array = []
var _adornos: Dictionary[String, PackedVector3Array] = {}
var _sueltas := 0
var _casas := 0
var _bodegas := 0


## Devuelve null solo si ningún intento sirvió; prueba_generador.gd vigila que no pase.
static func crear(numero: int) -> DatosMapa:
	for intento in INTENTOS:
		var datos := GeneradorMapas.new()._trazar(numero, intento)
		if datos and sirve(datos):
			return datos
	return null


## Va aparte del resto del trazo: no cambia ningún mapa.
static func clima_de(numero: int) -> DatosClima:
	return CLIMAS[hash([numero, "clima"]) % CLIMAS.size()]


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
	_inicio = Vector2(_azar.randi_range(24, 40), _azar.randi_range(124, 222))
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
	_trazar_pueblos()
	_sueltas = _azar.randi_range(4, 8)
	_reservar(_inicio, DESPEJE_BASE)
	_reservar(Vector2(puesto) + Vector2(PUESTO) / 2.0, DESPEJE_BASE - 4.0)
	for punto in _puntos:
		_reservar(punto, DESPEJE_PUNTO)
	_poner_casas()
	_poner_parcelas()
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
	datos.adornos = _adornos
	datos.arboles = VEGETACION[_azar.randi() % VEGETACION.size()]
	datos.clima = clima_de(numero)
	var apellidos := CON_AGUA if con_rio else SIN_AGUA
	datos.nombre = "%s %s" % [LUGARES[_azar.randi() % LUGARES.size()], apellidos[_azar.randi() % apellidos.size()]]
	datos.descripcion = "%s. %d casas%s." % ["Un río que se cruza por cinco puentes" if con_rio else "Campo abierto, sin río",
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
	var medio := _azar.randf_range(3.2, 6.0)
	var vaiven := _azar.randf_range(8.0, 24.0)
	var ritmo := _azar.randf_range(0.02, 0.045)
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
		for lado_de in [-1.0, 1.0]:
			_riberas.append(lugar + lado * lado_de * (medio + _azar.randf_range(2.5, 5.0)))
	var pasos: Array[Dictionary] = []
	for donde: int in [0, _azar.randi_range(36, 50), _azar.randi_range(76, 100)]:
		var lugar := curso[donde]
		if not Rect2(12, 12, LADO - 24, LADO - 24).has_point(lugar):
			return []
		var normal := (curso[donde + 1] - curso[maxi(donde - 1, 0)]).normalized().orthogonal()
		pasos.append({lugar = lugar, normal = normal if normal.dot(hacia) > 0.0 else -normal, medio = medio})
	return pasos


## Uno cerca de la base, otro hacia un costado, donde se disputa, y uno más.
func _elegir_puntos(hacia: Vector2) -> bool:
	var cerca := _buscar_punto(func() -> Vector2:
		return _inicio + hacia.rotated(_azar.randf_range(-0.7, 0.7)) * _azar.randf_range(46.0, 66.0))
	if cerca == Vector2.INF:
		return false
	_puntos.append(cerca)
	var costado := _buscar_punto(func() -> Vector2:
		var a_un_lado := hacia.orthogonal() * (1.0 if _azar.randf() < 0.5 else -1.0)
		return CENTRO + a_un_lado.rotated(_azar.randf_range(-0.6, 0.6)) * _azar.randf_range(48.0, 100.0))
	if costado == Vector2.INF:
		return false
	_puntos.append(costado)
	# El tercero, donde quede lugar de este lado.
	var otro := _buscar_punto(func() -> Vector2:
		return Vector2(_azar.randf_range(16.0, LADO / 2.0), _azar.randf_range(16.0, LADO - 16.0)))
	if otro == Vector2.INF:
		return false
	_puntos.append(otro)
	return true


func _buscar_punto(proponer: Callable) -> Vector2:
	for i in 80:
		var lugar: Vector2 = proponer.call()
		lugar = lugar.floor() + Vector2(0.5, 0.5)
		if not Rect2(11, 11, LADO - 22, LADO - 22).has_point(lugar) or lugar.distance_to(_inicio) < 40.0 \
				or lugar.distance_to(Vector2(LADO, LADO) - _inicio) < 40.0 or lugar.distance_to(CENTRO) < 26.0:
			continue
		var libre := _disco(lugar, DESPEJE_PUNTO + 1.0).all(func(c: Vector2i) -> bool: return _ver(c) != AGUA)
		for otro in _puntos:
			libre = libre and lugar.distance_to(otro) >= 50.0 and lugar.distance_to(Vector2(LADO, LADO) - otro) >= 50.0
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
	# Los demás pueden estar en cualquiera de las dos orillas.
	for cual in [1, 2]:
		var cerca := _inicio
		for meta in metas:
			for extremo: Vector2 in [meta, Vector2(LADO, LADO) - meta]:
				if _camino(_puntos[cual], extremo).size() > 0 \
						and (cerca == _inicio or extremo.distance_to(_puntos[cual]) < cerca.distance_to(_puntos[cual])):
					cerca = extremo
		_unir(_puntos[cual], cerca)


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


## Alrededor de cada bandera, un pueblo: dos calles a lo largo y tres a lo ancho, unidas al
## camino. Los lotes dan a la calle, parejos, y entre una fila de casas y otra queda el patio.
func _trazar_pueblos() -> void:
	for lugar in _puntos:
		var medio := Vector2(_azar.randf_range(26.0, 40.0), _azar.randf_range(15.0, 19.0))
		var de_lado := _azar.randf() < 0.5
		if de_lado:
			medio = Vector2(medio.y, medio.x)
		var pueblo := Rect2(lugar - medio, medio * 2.0)
		var suyas: Array[Array] = []
		# La plaza con la bandera queda a un lado de la primera calle, no debajo de ella.
		for i in 2:
			suyas.append(_calle(pueblo, not de_lado, (i * 2 - 1) * ENTRE_CALLES / 2.0))
		for i in 3:
			suyas.append(_calle(pueblo, de_lado, (i - 1) * maxf(medio.x, medio.y) * 0.9))
		for i in suyas.size():
			# Con una basta: las demás se cruzan entre sí.
			_unir_calle(suyas[i], lugar if i in [0, 3] else Vector2.INF)
		_frentes.append_array(suyas)


## Una calle recta con su vaivén, hasta donde haya agua. Devuelve [si va a lo ancho, sus celdas].
func _calle(pueblo: Rect2, a_lo_ancho: bool, corrida: float) -> Array:
	var centro := pueblo.get_center()
	var largo := pueblo.size.x if a_lo_ancho else pueblo.size.y
	var fase := _azar.randf() * TAU
	var celdas: PackedVector2Array = []
	for i in roundi(largo):
		var lejos := i - largo / 2.0
		var onda := corrida + sin(i / 13.0 + fase) * 1.4
		var lugar := centro + (Vector2(lejos, onda) if a_lo_ancho else Vector2(onda, lejos))
		if not Rect2(8, 8, LADO - 16, LADO - 16).has_point(lugar) or lugar.distance_to(_inicio) < DESPEJE_BASE + 4.0 \
				or lugar.distance_to(Vector2(LADO, LADO) - _inicio) < DESPEJE_BASE + 4.0 \
				or _disco(lugar, 6.0).any(func(c: Vector2i) -> bool: return _ver(c) == AGUA):
			continue
		celdas.append(lugar)
	return [a_lo_ancho, celdas]


func _unir_calle(calle: Array, plaza: Vector2) -> void:
	var celdas: PackedVector2Array = calle[1]
	for lugar in celdas:
		_reservar(lugar, MEDIO_CAMINO + 0.5)
		for celda in _disco(lugar, MEDIO_CAMINO):
			if _ver(celda) == SUELO:
				_poner(celda, CAMINO)
	if plaza != Vector2.INF and not celdas.is_empty():
		_unir(celdas[celdas.size() / 2], plaza)


## Si ahí no hay nada reservado ni otro obstáculo a menos de "margen".
func _cabe(zona: Rect2i, margen: int) -> bool:
	var pareja := Rect2i(Vector2i(LADO, LADO) - zona.end, zona.size)
	if not Rect2i(3, 3, LADO - 6, LADO - 6).encloses(zona) or pareja.intersects(zona.grow(margen)):
		return false
	var amplia := zona.grow(margen)
	for y in range(maxi(amplia.position.y, 0), mini(amplia.end.y, LADO)):
		for x in range(maxi(amplia.position.x, 0), mini(amplia.end.x, LADO)):
			var celda := Vector2i(x, y)
			if _ver(celda) in [CASA, ALTO, BAJO, ARBOL, ESTORBO] or (zona.has_point(celda) and _reservado[y * LADO + x]):
				return false
	return true


func _llenar(zona: Rect2i, que: String) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			_poner(Vector2i(x, y), que)


## Solo dibujo, y su pareja del otro lado.
func _adornar(pieza: String, zona: Rect2i, giro: int) -> void:
	var centro := Rect2(zona).get_center()
	var lista: PackedVector3Array = _adornos.get(pieza, PackedVector3Array())
	lista.append(Vector3(centro.x, centro.y, giro))
	lista.append(Vector3(LADO - centro.x, LADO - centro.y, (giro + 180) % 360))
	_adornos[pieza] = lista
	_reservar_zona(zona)


func _reservar_zona(zona: Rect2i) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			if _dentro(Vector2i(x, y)):
				_reservado[y * LADO + x] = 1
				_reservado[_reservado.size() - 1 - y * LADO - x] = 1


## Los lotes de cada calle, por los dos lados.
func _poner_casas() -> void:
	for frente in _frentes:
		for lado: int in [-1, 1]:
			_poner_lotes(frente[0], frente[1], lado)
	# Alguna casa sola junto al camino, de las que hay antes de llegar al pueblo.
	for i in CANDIDATAS:
		if _sueltas == 0:
			return
		var junto := _calles[_azar.randi() % _calles.size()]
		var tamano := Vector2i(_azar.randi_range(6, 9), _azar.randi_range(6, 9))
		var lado := Vector2.from_angle(_azar.randi_range(0, 3) * PI / 2.0)
		var zona := Rect2i(Vector2i(junto + lado * (MEDIO_CAMINO + 6.5)) - tamano / 2, tamano)
		if _cabe(zona, 9):
			_llenar(zona, CASA)
			_casas += 2
			_sueltas -= 1
			_vivir(zona, lado)


func _poner_lotes(a_lo_ancho: bool, calle: PackedVector2Array, lado: int) -> void:
	var i := _azar.randi_range(1, 4)
	# De la casa anterior: hasta dónde llega y en qué renglón está su frente.
	var antes := -100
	var frente_antes := 0
	while i < calle.size():
		var junto := calle[i]
		var ancho := _azar.randi_range(6, 9)
		var fondo := _azar.randi_range(6, 8)
		var bodega := _bodegas < 6 and _azar.randf() < 0.04
		if bodega:
			ancho = _azar.randi_range(11, 14)
			fondo = 10
		var baldio := _azar.randf() < 0.13
		var metido := 3 + _azar.randi_range(0, 1)
		var borde := roundi(junto.y if a_lo_ancho else junto.x) + lado * metido - (0 if lado > 0 else 1)
		var desde := roundi(junto.x if a_lo_ancho else junto.y)
		var zona := _lote(a_lo_ancho, desde, borde, lado, ancho, fondo)
		if baldio:
			_baldio(a_lo_ancho, desde, borde, lado)
			antes = -100
			i += 13
			continue
		if not _cabe(zona, ENTRE_CASAS):
			i += 2
			continue
		_llenar(zona, CASA)
		if bodega:
			_bodegas += 2
		else:
			_casas += 2
		# La barda sigue la línea de la calle y cierra el patio entre las dos casas.
		var hueco := desde - antes
		if hueco >= ENTRE_CASAS and hueco <= 8 and _azar.randf() < 0.4:
			_barda(_lote(a_lo_ancho, antes, frente_antes, lado, hueco, 1), ALTO)
		var hacia := Vector2(0, lado) if a_lo_ancho else Vector2(lado, 0)
		# El lindero, hacia el fondo.
		if _azar.randf() < 0.4:
			_barda(_lote(a_lo_ancho, desde, borde + lado * fondo, lado, 1, _azar.randi_range(3, 5)), ALTO if _azar.randf() < 0.5 else BAJO)
		_vivir(zona, -hacia)
		antes = desde + ancho
		frente_antes = borde
		i += ancho + _azar.randi_range(ENTRE_CASAS, 6)


## Desde el borde de la calle hacia adentro.
func _lote(a_lo_ancho: bool, desde: int, borde: int, lado: int, ancho: int, fondo: int) -> Rect2i:
	var inicio := borde if lado > 0 else borde - fondo + 1
	return Rect2i(desde, inicio, ancho, fondo) if a_lo_ancho else Rect2i(inicio, desde, fondo, ancho)


## Pega con las casas, pero nunca tapa una calle ni otra cosa.
func _barda(zona: Rect2i, que: String) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			if not _dentro(Vector2i(x, y)) or _ver(Vector2i(x, y)) != SUELO or _reservado[y * LADO + x]:
				return
	_llenar(zona, que)


## Un lote sin casa: su barda al frente, y adentro árboles, un coche o los juegos de los niños.
func _baldio(a_lo_ancho: bool, desde: int, borde: int, lado: int) -> void:
	var lote := _lote(a_lo_ancho, desde + 1, borde, lado, 10, 9)
	if not _cabe(lote, 2):
		return
	_barda(_lote(a_lo_ancho, desde + 1, borde, lado, 7, 1), ALTO)
	var adentro := _lote(a_lo_ancho, desde + 3, borde + lado * 4, lado, 5, 3)
	match _azar.randi_range(0, 2):
		0:
			_coche(Rect2i(adentro.position, Vector2i(4, 2)))
		1:
			_adornar("columpios", Rect2i(adentro.position, Vector2i(5, 2)), 0)
		_:
			for i in 3:
				var celda := adentro.position + Vector2i(_azar.randi_range(0, adentro.size.x - 1), _azar.randi_range(0, adentro.size.y - 1))
				if _ver(celda) == SUELO:
					_poner(celda, ARBOL)
	_reservar_zona(lote)


func _coche(zona: Rect2i) -> void:
	if _cabe(zona, 2):
		_llenar(zona, ESTORBO)
		_adornar("coche_%d" % _azar.randi_range(1, 3), zona, 0 if zona.size.x > zona.size.y else 90)


## Lo que deja la gente, junto a su casa: atrás la ropa tendida, al frente el coche.
func _vivir(casa: Rect2i, hacia_la_calle: Vector2) -> void:
	var atras := Vector2i(-hacia_la_calle.round())
	var centro := casa.get_center()
	if _azar.randf() < 0.45:
		var medida := Vector2i(5, 1) if atras.x == 0 else Vector2i(1, 5)
		var lejos := (casa.size.y if atras.x == 0 else casa.size.x) / 2 + 3
		_dejar("tendedero", Rect2i(centro + atras * lejos - medida / 2, medida), 0 if atras.x == 0 else 90)
	if _azar.randf() < 0.3:
		var lejos := (casa.size.y if atras.x == 0 else casa.size.x) / 2 + 2
		_dejar(["juguetes", "bicicleta", "maletas"][_azar.randi_range(0, 2)],
			Rect2i(centro + atras * lejos + Vector2i(atras.y, atras.x) * 2 - Vector2i.ONE, Vector2i(2, 2)), _azar.randi_range(0, 3) * 90)
	if _azar.randf() < 0.2:
		var costado := Vector2i(atras.y, atras.x)
		var medida := Vector2i(4, 2) if atras.x == 0 else Vector2i(2, 4)
		_coche(Rect2i(centro + costado * ((casa.size.x if atras.x == 0 else casa.size.y) / 2 + 5) - medida / 2, medida))


func _dejar(pieza: String, zona: Rect2i, giro: int) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			if not _dentro(Vector2i(x, y)) or _ver(Vector2i(x, y)) != SUELO:
				return
	_adornar(pieza, zona, giro)


## Parcelas entre los caminos: huertas en hileras, viñas y potreros, con su cerca en el lindero.
func _poner_parcelas() -> void:
	var pares := _azar.randi_range(9, 14)
	for i in CANDIDATAS:
		if pares == 0:
			return
		var tamano := Vector2i(_azar.randi_range(20, 36), _azar.randi_range(16, 28))
		var zona := Rect2i(Vector2i(_azar.randi_range(4, LADO - 40), _azar.randi_range(4, LADO - 32)), tamano)
		if not _cabe(zona, 3):
			continue
		pares -= 1
		_cercar(zona)
		match _azar.randi_range(0, 3):
			0, 1:
				var cada := _azar.randi_range(4, 5)
				for y in range(zona.position.y + 4, zona.end.y - 3, cada):
					for x in range(zona.position.x + 4, zona.end.x - 3, cada):
						if _azar.randf() < 0.86:
							_poner(Vector2i(x, y), ARBOL)
			2:
				for y in range(zona.position.y + 3, zona.end.y - 3, 4):
					for x in range(zona.position.x + 3, zona.end.x - 8, 6):
						if _azar.randf() < 0.9:
							_dejar("vid", Rect2i(x, y, 6, 1), 0)
		_reservar_zona(zona)


## Por tramos: lo que falta ya se cayó o es la entrada.
func _cercar(zona: Rect2i) -> void:
	for lado in 4:
		if _azar.randf() < 0.3:
			continue
		var largo := zona.size.x if lado < 2 else zona.size.y
		var fijo := (zona.position.y if lado == 0 else zona.end.y - 1) if lado < 2 else (zona.position.x if lado == 2 else zona.end.x - 1)
		var i := _azar.randi_range(1, 4)
		while i < largo - 5:
			var tramo := mini(_azar.randi_range(4, 9), largo - i - 1)
			var suyo := Rect2i(zona.position.x + i, fijo, tramo, 1) if lado < 2 else Rect2i(fijo, zona.position.y + i, 1, tramo)
			_llenar(suyo, BAJO)
			i += tramo + _azar.randi_range(4, 9)


## Los montes van juntos y se ralean en la orilla; junto al río, una hilera; en el campo, alguno.
func _poner_arboles() -> void:
	var monte := FastNoiseLite.new()
	monte.seed = _azar.randi()
	monte.frequency = 0.035
	for y in range(1, LADO - 1):
		for x in range(1, LADO / 2):
			var orilla := mini(mini(x, y), LADO - 1 - y)
			var tupido := monte.get_noise_2d(x, y) + maxf(0.0, 0.3 - orilla / 60.0)
			if tupido > 0.3 and _azar.randf() < minf((tupido - 0.24) * 2.2, 0.36):
				_plantar(Vector2i(x, y))
			elif _azar.randf() < 0.0015:
				_plantar(Vector2i(x, y))
	for lugar in _riberas:
		if _azar.randf() < 0.3:
			_plantar(Vector2i(lugar))


## Lejos de casas y muros: entre un árbol y una pared se atoraría un vehículo.
func _plantar(celda: Vector2i) -> void:
	if _reservado[celda.y * LADO + celda.x] or _ver(celda) != SUELO:
		return
	for y in range(-3, 4):
		for x in range(-3, 4):
			var otra := celda + Vector2i(x, y)
			if _dentro(otra) and _ver(otra) in [CASA, ALTO, BAJO, ESTORBO]:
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
