class_name BuscadorRutas
extends RefCounted
## Encuentra caminos en la rejilla y los endereza, para que las unidades
## caminen en línea recta en lugar de ir de celda en celda.
##
## Un muro bajo no es pisable, pero un soldado lo brinca si rodearlo es más largo. En la ruta
## queda como dos puntos seguidos, uno a cada lado: ver brinco().

## Espacio que se deja a cada lado. Debe ser menor que media celda.
const HOLGURA := 0.32
const PASO := 0.2
const NINGUNA := Vector2i(-1, -1)
## Un rincón de menos celdas que esto, aislado para los vehículos, no les sirve.
const RINCON := 60
## Hasta dónde se busca un rodeo antes de decir que un edificio cierra el paso.
const RODEO := 12
## Lo que pesa para un tanque cada metro entre muros o árboles: rodea si no es largo.
const PESO_AL_APLASTAR := 4.0
## Lo que puede estorbar de más un atajo: tanto por uno y metros.
const PISA_DE_MAS := 1.1
const ROZA := 0.3
## Y para un soldado, brincar un muro bajo: lo que tarda de más, en metros.
const PESO_AL_BRINCAR := 2.4

## Sube cada vez que cambia por dónde se pasa o qué tan despacio.
var cambios := 0

var _mapa: MapaSim
## Para vehículos: las rutas de los soldados. Un vehículo cabe donde la celda y sus
## ocho vecinas están libres y sin escombro. Con null son las rutas de los soldados.
var _base: BuscadorRutas
## Para tanques: también cabe donde lo que estorba se puede romper.
var _aplasta := false
var _rejilla := AStarGrid2D.new()
## A qué zona conectada pertenece cada celda. 0 significa obstáculo.
var _zonas: PackedInt32Array
var _ultima_zona := 0
## 1 si la celda y sus ocho vecinas son transitables.
var _despejadas: PackedByteArray
## Celdas que se cruzan despacio. Las rutas las rodean si conviene.
var _pesadas: Dictionary[Vector2i, bool] = {}
## Para soldados: 1 en los muros bajos con lugar a los dos lados para brincarlos, y 1 en esos
## y en lo que los toca.
var _bardas: PackedByteArray
var _junto_a_barda: PackedByteArray
## La misma rejilla, pero con esos muros abiertos. Va aparte porque deja cortar en diagonal
## la esquina de uno: ver _con_brincos().
var _brincando: AStarGrid2D


func _init(mapa: MapaSim, base: BuscadorRutas = null, aplasta := false) -> void:
	_mapa = mapa
	_aplasta = aplasta
	_base = base
	_brincando = AStarGrid2D.new() if base == null else null
	for rejilla in _rejillas():
		rejilla.region = Rect2i(0, 0, mapa.ancho, mapa.alto)
		rejilla.offset = Vector2(0.5, 0.5)
		rejilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		rejilla.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		rejilla.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		rejilla.update()
	revisar_mapa()
	if _aplasta:
		_pesar_todo()
	elif mapa.nieve and base == null:
		for y in mapa.alto:
			for x in mapa.ancho:
				if mapa.tipo(Vector2i(x, y)) == MapaSim.Celda.HIELO:
					_poner_peso(Vector2i(x, y), 1.0 / MapaSim.FRENO_HIELO)
					_pesadas[Vector2i(x, y)] = true


func _rejillas() -> Array[AStarGrid2D]:
	return [_rejilla, _brincando] if _brincando else [_rejilla]


func _tapar(celda: Vector2i, tapada: bool) -> void:
	_rejilla.set_point_solid(celda, tapada)
	if _brincando:
		_brincando.set_point_solid(celda, tapada)


func _poner_peso(celda: Vector2i, peso: float) -> void:
	_rejilla.set_point_weight_scale(celda, peso)
	if _brincando:
		_brincando.set_point_weight_scale(celda, peso)


## Vuelve a leer el mapa. Hay que llamarlo si cambió por dónde se puede pasar; en
## las rutas de vehículos, después de actualizar las de los soldados.
func revisar_mapa() -> void:
	cambios += 1
	var abiertas := _marcar_zonas()
	for rejilla in _rejillas():
		rejilla.fill_solid_region(rejilla.region, false)
	# Por tramos: celda por celda, un mapa de 512 metros tardaba segundos en abrir.
	var i := abiertas.find(0)
	while i != -1:
		var fin_de_fila := (i / _mapa.ancho + 1) * _mapa.ancho
		var fin := abiertas.find(1, i)
		fin = fin_de_fila if fin == -1 else mini(fin, fin_de_fila)
		for rejilla in _rejillas():
			rejilla.fill_solid_region(Rect2i(i % _mapa.ancho, i / _mapa.ancho, fin - i, 1), true)
		i = abiertas.find(0, fin) if fin < abiertas.size() else -1
	_despejadas = _encoger(abiertas)
	if _brincando:
		_bardas.resize(abiertas.size())
		_bardas.fill(0)
		_junto_a_barda.resize(abiertas.size())
		_junto_a_barda.fill(0)
		for lugar in _mapa.muros_bajos():
			var barda := Vector2i(lugar % _mapa.ancho, lugar / _mapa.ancho)
			_revisar_barda(barda)
			var lado := _lado_del_brinco(barda, Vector2.ONE)
			if lado != Vector2i.ZERO and zona(barda + lado) != zona(barda - lado):
				# Brincando se llega: es el mismo terreno.
				_unir(zona(barda + lado), zona(barda - lado))


## Pone un obstáculo rodeado de celdas libres. Como siempre se puede pasar
## alrededor, las zonas conectadas no cambian y basta con revisar esas celdas.
func cerrar_bloque(bloque: Rect2i) -> void:
	cambios += 1
	for y in range(bloque.position.y, bloque.end.y):
		for x in range(bloque.position.x, bloque.end.x):
			_tapar(Vector2i(x, y), true)
			_zonas[y * _mapa.ancho + x] = 0
	_revisar_despejadas(bloque.grow(1).intersection(Rect2i(0, 0, _mapa.ancho, _mapa.alto)))
	_revisar_bardas(bloque)


## Vuelve a leer qué tan despacio se cruzan esas celdas.
func pesar(zona: Rect2i) -> void:
	cambios += 1
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var celda := Vector2i(x, y)
			var freno := _mapa.freno(celda)
			if _aplasta:
				freno = 1.0 / PESO_AL_APLASTAR if _hay_que_romper(celda) else 1.0
			if _base:
				freno *= _mapa.freno_de_vehiculos(celda)
			_poner_peso(celda, 1.0 / freno)
			if freno < 1.0:
				_pesadas[celda] = true
			else:
				_pesadas.erase(celda)
	_revisar_bardas(zona)


## Se quitó un obstáculo: suma a la zona vecina lo que ahora se puede pisar, también
## los rincones que habían quedado aislados. Nunca revisa el mapa entero, que tarda
## más de 100 ms.
func abrir_bloque(bloque: Rect2i) -> void:
	cambios += 1
	var region := bloque.grow(1).intersection(Rect2i(0, 0, _mapa.ancho, _mapa.alto))
	var tocada := region
	var vistas: Dictionary[Vector2i, bool] = {}
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var origen := Vector2i(x, y)
			if vistas.has(origen) or zona(origen) != 0 or not _se_pisa(origen):
				continue
			vistas[origen] = true
			var parte: Array[Vector2i] = [origen]
			var numero := 0
			var i := 0
			while i < parte.size():
				for lado in MapaSim.LADOS:
					var vecina := parte[i] + lado
					var suya := zona(vecina)
					if suya != 0 and numero != 0 and suya != numero:
						_unir(suya, numero)
						suya = numero
					if suya != 0:
						numero = suya
					elif not vistas.has(vecina) and _se_pisa(vecina):
						vistas[vecina] = true
						parte.append(vecina)
				i += 1
			if numero == 0:
				if _base and parte.size() < RINCON:
					continue
				_ultima_zona += 1
				numero = _ultima_zona
			for celda in parte:
				_zonas[celda.y * _mapa.ancho + celda.x] = numero
				_tapar(celda, false)
				tocada = tocada.merge(Rect2i(celda, Vector2i.ONE))
	_revisar_despejadas(tocada.grow(1).intersection(Rect2i(0, 0, _mapa.ancho, _mapa.alto)))
	_revisar_bardas(tocada)


## Junta dos zonas en una.
func _unir(vieja: int, numero: int) -> void:
	for i in _zonas.size():
		if _zonas[i] == vieja:
			_zonas[i] = numero


## Cierra celdas sueltas que pueden partir el terreno en dos, como las de un puente.
## Volver a marcar todo el mapa se notaría como un tirón: solo se recorre el lado
## que quedó aparte.
func cerrar_celdas(celdas: Array[Vector2i]) -> void:
	cambios += 1
	var tocada := Rect2i(celdas[0], Vector2i.ONE)
	for celda in celdas:
		_zonas[celda.y * _mapa.ancho + celda.x] = 0
		_tapar(celda, true)
		tocada = tocada.merge(Rect2i(celda, Vector2i.ONE))
	# Una celda de cada orilla que ya no se comunica con las otras.
	var orillas: Array[Vector2i] = []
	var probadas: Array[Vector2i] = []
	for celda in celdas:
		for lado in MapaSim.LADOS:
			var vecina := celda + lado
			if zona(vecina) == 0 or probadas.has(vecina):
				continue
			# Casi siempre se llega a la más próxima en unos pasos, sin buscar lejos.
			var cerca := NINGUNA
			for otra in probadas:
				if cerca == NINGUNA or vecina.distance_squared_to(otra) < vecina.distance_squared_to(cerca):
					cerca = otra
			probadas.append(vecina)
			if (cerca == NINGUNA or _rejilla.get_id_path(vecina, cerca).is_empty()) \
					and not orillas.any(func(otra: Vector2i) -> bool:
						return not _rejilla.get_id_path(vecina, otra).is_empty()):
				orillas.append(vecina)
	for k in orillas.size():
		# La primera conserva su número: basta con saber si es un rincón.
		var parte := _alcanzables(orillas[k], RINCON if k == 0 else _zonas.size())
		var numero := 0
		if parte.size() >= RINCON:
			if k == 0:
				continue
			_ultima_zona += 1
			numero = _ultima_zona
		for celda in parte:
			_zonas[celda.y * _mapa.ancho + celda.x] = numero
			if numero == 0:
				_tapar(celda, true)
				tocada = tocada.merge(Rect2i(celda, Vector2i.ONE))
	_revisar_despejadas(tocada.grow(1).intersection(Rect2i(0, 0, _mapa.ancho, _mapa.alto)))
	_revisar_bardas(tocada)


## Las celdas a las que se llega desde ahí. Deja de buscar al juntar "tope".
func _alcanzables(origen: Vector2i, tope: int) -> Array[Vector2i]:
	var parte: Array[Vector2i] = [origen]
	var vistas: PackedByteArray = []
	vistas.resize(_zonas.size())
	vistas[origen.y * _mapa.ancho + origen.x] = 1
	var i := 0
	while i < parte.size() and parte.size() < tope:
		for lado in MapaSim.LADOS:
			var vecina := parte[i] + lado
			if zona(vecina) != 0 and vistas[vecina.y * _mapa.ancho + vecina.x] == 0:
				vistas[vecina.y * _mapa.ancho + vecina.x] = 1
				parte.append(vecina)
		i += 1
	return parte


## Lo mismo para vehículos, que necesitan un metro más. Los rincones que quedan
## aislados dejan de contar como transitables.
func bloquear_vehiculos(bloque: Rect2i) -> void:
	cambios += 1
	var rincones: Variant = rincones_tras(bloque)
	if rincones == null:
		revisar_mapa()
		return
	var cerradas: Array[Vector2i] = rincones
	var region := bloque.grow(1).intersection(Rect2i(0, 0, _mapa.ancho, _mapa.alto))
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			cerradas.append(Vector2i(x, y))
	for celda in cerradas:
		_rejilla.set_point_solid(celda, true)
		_zonas[celda.y * _mapa.ancho + celda.x] = 0
		region = region.merge(Rect2i(celda, Vector2i.ONE))
	_revisar_despejadas(region.grow(1).intersection(Rect2i(0, 0, _mapa.ancho, _mapa.alto)))


## Celdas que un edificio ahí dejaría aisladas para los vehículos, casi siempre
## ninguna. Devuelve null si partiría en dos el terreno o el rodeo es muy largo.
func rincones_tras(bloque: Rect2i) -> Variant:
	var tapado := bloque.grow(1)
	var tramos: Array[Vector2i] = []
	var borde := contorno(bloque.grow(2))
	for i in borde.size():
		# Celdas seguidas del contorno se tocan: basta con la primera de cada tramo.
		if zona(borde[i]) != 0 and zona(borde[i - 1]) == 0:
			tramos.append(borde[i])
	var rincones: Array[Vector2i] = []
	if tramos.size() < 2:
		return rincones
	var hay_grande := false
	var vistas: Dictionary[Vector2i, bool] = {}
	for tramo in tramos:
		if vistas.has(tramo):
			continue
		var parte: Array[Vector2i] = [tramo]
		vistas[tramo] = true
		# Si llega al límite de la búsqueda, sigue más allá: no es un rincón.
		var sigue := false
		var i := 0
		while i < parte.size():
			sigue = sigue or not bloque.grow(RODEO - 1).has_point(parte[i])
			for lado in MapaSim.LADOS:
				var vecina := parte[i] + lado
				if zona(vecina) != 0 and not vistas.has(vecina) and not tapado.has_point(vecina) \
						and bloque.grow(RODEO).has_point(vecina):
					vistas[vecina] = true
					parte.append(vecina)
			i += 1
		if parte.size() < RINCON and not sigue:
			rincones.append_array(parte)
		elif hay_grande:
			return null
		else:
			hay_grande = true
	return rincones


## Las celdas del borde de un rectángulo, una tras otra.
static func contorno(marco: Rect2i) -> Array[Vector2i]:
	var celdas: Array[Vector2i] = []
	var fin := marco.end - Vector2i.ONE
	for x in range(marco.position.x, fin.x):
		celdas.append(Vector2i(x, marco.position.y))
	for y in range(marco.position.y, fin.y):
		celdas.append(Vector2i(fin.x, y))
	for x in range(fin.x, marco.position.x, -1):
		celdas.append(Vector2i(x, fin.y))
	for y in range(fin.y, marco.position.y, -1):
		celdas.append(Vector2i(marco.position.x, y))
	return celdas


## Puntos desde "desde" (sin incluirlo) hasta "hasta". Vacía si no hay camino.
## Sale celda por celda: enderezar() la mejora, pero cuesta más.
func ruta(desde: Vector2, hasta: Vector2) -> PackedVector2Array:
	var inicio := Vector2i(desde.floor())
	var fin := Vector2i(hasta.floor())
	if zona(inicio) == 0 or zona(inicio) != zona(fin):
		return []
	# El centro de la primera celda se conserva: ir directo al segundo punto podría rozar un muro.
	var puntos: PackedVector2Array = []
	if _brincando:
		puntos = _con_brincos(_brincando.get_point_path(inicio, fin))
	if puntos.is_empty():
		puntos = _rejilla.get_point_path(inicio, fin)
	if puntos:
		puntos.append(hasta)
	return puntos


## Hacia dónde brinca una barda quien va de un punto al otro, o cero si no hay ninguna en medio.
func brinco(desde: Vector2, hasta: Vector2) -> Vector2i:
	var medio := Vector2i(((desde + hasta) * 0.5).floor())
	if not se_brinca(medio) or not is_equal_approx(desde.distance_squared_to(hasta), 4.0):
		return Vector2i.ZERO
	return Vector2i((hasta - desde).sign())


## Si ahí hay un muro bajo que un soldado puede brincar.
func se_brinca(celda: Vector2i) -> bool:
	return _brincando != null and _mapa.contiene(celda) and _bardas[celda.y * _mapa.ancho + celda.x] == 1


## Pone, en lugar de cada barda, desde dónde se brinca y dónde se cae. Donde el camino cortaba
## la esquina de una, la rodea. Devuelve una lista vacía si pasa entre dos: por ahí no se cabe.
func _con_brincos(puntos: PackedVector2Array) -> PackedVector2Array:
	var resultado: PackedVector2Array = []
	for i in puntos.size():
		var punto := puntos[i]
		if _junto_a_barda[int(punto.y) * _mapa.ancho + int(punto.x)] == 0 or i == 0:
			resultado.append(punto)
			continue
		var antes := resultado[-1]
		if se_brinca(Vector2i(punto)):
			var lado := Vector2(_lado_del_brinco(Vector2i(punto), puntos[i + 1] - puntos[i - 1]))
			if lado == Vector2.ZERO or antes.distance_squared_to(punto - lado) > 1.1:
				return []
			if antes != punto - lado:
				resultado.append(punto - lado)
			resultado.append(punto + lado)
			continue
		if antes.x != punto.x and antes.y != punto.y:
			var una := Vector2(antes.x, punto.y)
			var otra := Vector2(punto.x, antes.y)
			if se_brinca(Vector2i(una)):
				if se_brinca(Vector2i(otra)):
					return []
				resultado.append(otra)
			elif se_brinca(Vector2i(otra)):
				resultado.append(una)
		if antes != punto:
			resultado.append(punto)
	return resultado


## Por dónde se cruza esa barda yendo hacia allá: hacen falta los dos lados libres.
func _lado_del_brinco(celda: Vector2i, rumbo: Vector2) -> Vector2i:
	var mejor := Vector2i.ZERO
	var a_favor := 0.0
	for eje: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var va := rumbo.dot(eje)
		if absf(va) > a_favor and zona(celda + eje) != 0 and zona(celda - eje) != 0:
			a_favor = absf(va)
			mejor = eje if va > 0.0 else -eje
	return mejor


func _revisar_barda(celda: Vector2i) -> void:
	var se_puede := _lado_del_brinco(celda, Vector2.ONE) != Vector2i.ZERO
	_bardas[celda.y * _mapa.ancho + celda.x] = int(se_puede)
	_brincando.set_point_solid(celda, not se_puede)
	_brincando.set_point_weight_scale(celda, PESO_AL_BRINCAR if se_puede else 1.0)
	if se_puede:
		var cerca := Rect2i(celda, Vector2i.ONE).grow(1).intersection(_rejilla.region)
		for y in range(cerca.position.y, cerca.end.y):
			for x in range(cerca.position.x, cerca.end.x):
				_junto_a_barda[y * _mapa.ancho + x] = 1


## Cambió algo ahí: puede que una barda ya no esté o que no quede lugar para brincarla.
func _revisar_bardas(region: Rect2i) -> void:
	if _brincando == null:
		return
	var cerca := region.grow(1).intersection(_rejilla.region)
	for y in range(cerca.position.y, cerca.end.y):
		for x in range(cerca.position.x, cerca.end.x):
			var celda := Vector2i(x, y)
			if _mapa.tipo(celda) == MapaSim.Celda.MURO_BAJO:
				_revisar_barda(celda)
			elif _bardas[y * _mapa.ancho + x]:
				_bardas[y * _mapa.ancho + x] = 0
				_brincando.set_point_weight_scale(celda, 1.0 / _mapa.freno(celda))


## Endereza lo que queda de una ruta desde donde está la unidad.
func enderezar(desde: Vector2, puntos: PackedVector2Array) -> PackedVector2Array:
	var todos: PackedVector2Array = [desde]
	todos.append_array(puntos)
	return _enderezar(_sin_puntos_alineados(todos))


## La celda libre más cercana al punto dentro de la misma zona conectada.
## Así una orden sobre el agua o un edificio lleva al lugar más cercano posible.
func celda_cercana(punto: Vector2, en_zona: int, ocupadas: Dictionary[Vector2i, bool]) -> Vector2i:
	var halladas := celdas_cercanas(punto, en_zona, ocupadas, 1)
	return halladas[0] if halladas else NINGUNA


## Las celdas libres más cercanas al punto, de la más próxima a la más lejana.
## Puede devolver menos de las pedidas si la zona no tiene suficientes.
func celdas_cercanas(punto: Vector2, en_zona: int, ocupadas: Dictionary[Vector2i, bool],
		cuantas: int) -> Array[Vector2i]:
	var centro := Vector2i(punto.floor())
	var halladas: Array[Vector2i] = []
	var tope := maxi(_mapa.ancho, _mapa.alto) + _distancia_al_mapa(centro)
	var radio := 0
	while radio <= tope:
		for celda in _anillo(centro, radio):
			if zona(celda) == en_zona and not ocupadas.has(celda):
				halladas.append(celda)
		if halladas.size() >= cuantas:
			# Un anillo es cuadrado: sus esquinas quedan más lejos que el centro de
			# un lado de los anillos siguientes. Se revisan también esos.
			tope = mini(tope, ceili(radio * 1.42) + 1)
		radio += 1
	halladas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var lejos_a := punto.distance_squared_to(Vector2(a) + Vector2(0.5, 0.5))
		var lejos_b := punto.distance_squared_to(Vector2(b) + Vector2(0.5, 0.5))
		# El desempate por posición mantiene la partida repetible.
		return a < b if lejos_a == lejos_b else lejos_a < lejos_b)
	return halladas.slice(0, cuantas)


func zona(celda: Vector2i) -> int:
	return _zonas[celda.y * _mapa.ancho + celda.x] if _mapa.contiene(celda) else 0


## Es zona() de todo el mapa a la vez.
func zonas() -> PackedInt32Array:
	return _zonas


## Si se puede caminar en línea recta sin rozar obstáculos.
func paso_libre(desde: Vector2, hasta: Vector2) -> bool:
	var pasos := ceili(desde.distance_to(hasta) / PASO)
	var salto := (hasta - desde) / maxi(pasos, 1)
	var punto := desde
	for i in pasos:
		punto += salto
		if not cabe(punto):
			return false
	return true


func freno_en(punto: Vector2) -> float:
	return 1.0 if _pesadas.is_empty() and not _mapa.nieve else _mapa.freno_al_andar(Vector2i(punto.floor()))


func freno_de_vehiculos_en(punto: Vector2) -> float:
	return _mapa.freno_de_vehiculos(Vector2i(punto.floor()))


## Si la unidad puede estar parada ahí sin tocar obstáculos.
func cabe(punto: Vector2) -> bool:
	var x := floori(punto.x)
	var y := floori(punto.y)
	if x < 0 or y < 0 or x >= _mapa.ancho or y >= _mapa.alto:
		return false
	var i := y * _mapa.ancho + x
	# Casi todo el terreno está lejos de obstáculos y se resuelve aquí.
	if _despejadas[i]:
		return true
	return _zonas[i] != 0 \
		and zona(Vector2i(floori(punto.x - HOLGURA), floori(punto.y - HOLGURA))) != 0 \
		and zona(Vector2i(floori(punto.x + HOLGURA), floori(punto.y - HOLGURA))) != 0 \
		and zona(Vector2i(floori(punto.x - HOLGURA), floori(punto.y + HOLGURA))) != 0 \
		and zona(Vector2i(floori(punto.x + HOLGURA), floori(punto.y + HOLGURA))) != 0


func _sin_puntos_alineados(puntos: PackedVector2Array) -> PackedVector2Array:
	var resultado: PackedVector2Array = [puntos[0]]
	for i in range(1, puntos.size()):
		var es_esquina := i < puntos.size() - 1 \
			and puntos[i] - puntos[i - 1] != puntos[i + 1] - puntos[i]
		if es_esquina or i == puntos.size() - 1:
			resultado.append(puntos[i])
	return resultado


## Se salta los puntos intermedios mientras el siguiente se alcance en línea recta.
func _enderezar(puntos: PackedVector2Array) -> PackedVector2Array:
	var resultado: PackedVector2Array = []
	var actual := 0
	while actual < puntos.size() - 1:
		var siguiente := actual + 1
		var pisa := _estorbo(puntos[actual], puntos[siguiente])
		while siguiente + 1 < puntos.size() and paso_libre(puntos[actual], puntos[siguiente + 1]):
			pisa += _estorbo(puntos[siguiente], puntos[siguiente + 1])
			if not _vale_atajo(puntos[actual], puntos[siguiente + 1], pisa):
				break
			siguiente += 1
		resultado.append(puntos[siguiente])
		actual = siguiente
	return resultado


## Si se puede ir en recta sin pasar por el punto de en medio.
func atajo_libre(desde: Vector2, por: Vector2, hasta: Vector2) -> bool:
	return paso_libre(desde, hasta) and _vale_atajo(desde, hasta, _estorbo(desde, por) + _estorbo(por, hasta))


## Si una recta no se mete en algo que la ruta quizá rodeaba, como alambre. A un vehículo le
## basta con no pisar más que por su ruta, que ya cruzaba lo que "pisa": dando vueltas para
## tocar un punto pierde más.
func _vale_atajo(desde: Vector2, hasta: Vector2, pisa: float) -> bool:
	return not _cruza_pesadas(desde, hasta) \
		or (_base != null and _estorbo(desde, hasta) <= pisa * PISA_DE_MAS + ROZA)


func _cruza_pesadas(desde: Vector2, hasta: Vector2) -> bool:
	if _pesadas.is_empty():
		return false
	var pasos := ceili(desde.distance_to(hasta) / PASO)
	for i in pasos + 1:
		if _pesadas.has(Vector2i(desde.lerp(hasta, float(i) / maxi(pasos, 1)).floor())):
			return true
	return false


## Metros que cuesta de más, en una recta, lo que se cruza despacio.
func _estorbo(desde: Vector2, hasta: Vector2) -> float:
	if _pesadas.is_empty():
		return 0.0
	var largo := desde.distance_to(hasta)
	var pasos := ceili(largo / PASO)
	var suma := 0.0
	for i in pasos:
		var celda := Vector2i(desde.lerp(hasta, (i + 0.5) / pasos).floor())
		if _pesadas.has(celda):
			suma += _rejilla.get_point_weight_scale(celda) - 1.0
	return suma * largo / maxi(pasos, 1)


## Reparte el terreno en zonas conectadas. Devuelve 1 donde quedó alguna.
func _marcar_zonas() -> PackedByteArray:
	var ancho := _mapa.ancho
	var abiertas := _pisables()
	var sin_ver := abiertas.duplicate()
	var total := sin_ver.size()
	_zonas.resize(total)
	_zonas.fill(0)
	var numero := 0
	var origen := sin_ver.find(1)
	while origen != -1:
		numero += 1
		sin_ver[origen] = 0
		var por_ver: PackedInt32Array = [origen]
		var vista := 0
		while vista < por_ver.size():
			var i := por_ver[vista]
			vista += 1
			_zonas[i] = numero
			var x := i % ancho
			if x > 0 and sin_ver[i - 1]:
				sin_ver[i - 1] = 0
				por_ver.append(i - 1)
			if x < ancho - 1 and sin_ver[i + 1]:
				sin_ver[i + 1] = 0
				por_ver.append(i + 1)
			if i >= ancho and sin_ver[i - ancho]:
				sin_ver[i - ancho] = 0
				por_ver.append(i - ancho)
			if i + ancho < total and sin_ver[i + ancho]:
				sin_ver[i + ancho] = 0
				por_ver.append(i + ancho)
		if _base and por_ver.size() < RINCON:
			for i in por_ver:
				_zonas[i] = 0
				abiertas[i] = 0
		origen = sin_ver.find(1, origen)
	_ultima_zona = numero
	return abiertas


## Lo mismo que _se_pisa(), de todo el mapa a la vez.
func _pisables() -> PackedByteArray:
	if _base == null:
		return _mapa.pisables()
	var caben := _base._despejadas.duplicate()
	if _aplasta:
		# Lo que estorba y se puede romper no cuenta.
		var suelo := _mapa.pisables()
		var rotas := _mapa.rompibles()
		var i := rotas.find(1)
		while i != -1:
			suelo[i] = 1
			i = rotas.find(1, i + 1)
		caben = _encoger(suelo)
	var estorbos := _mapa.estorbos_de_vehiculo()
	var k := estorbos.find(1)
	while k != -1:
		caben[k] = 0
		k = estorbos.find(1, k + 1)
	return caben


## Deja en 1 solo las celdas que tienen en 1 también a sus ocho vecinas.
func _encoger(celdas: PackedByteArray) -> PackedByteArray:
	var ancho := _mapa.ancho
	var total := celdas.size()
	var a_lo_ancho := celdas.duplicate()
	var i := celdas.find(0)
	while i != -1:
		var x := i % ancho
		if x > 0:
			a_lo_ancho[i - 1] = 0
		if x < ancho - 1:
			a_lo_ancho[i + 1] = 0
		i = celdas.find(0, i + 1) if i + 1 < total else -1
	for y in _mapa.alto:
		a_lo_ancho[y * ancho] = 0
		a_lo_ancho[(y + 1) * ancho - 1] = 0
	var resultado := a_lo_ancho.duplicate()
	i = a_lo_ancho.find(0)
	while i != -1:
		if i >= ancho:
			resultado[i - ancho] = 0
		if i + ancho < total:
			resultado[i + ancho] = 0
		i = a_lo_ancho.find(0, i + 1) if i + 1 < total else -1
	for x in ancho:
		resultado[x] = 0
		resultado[total - 1 - x] = 0
	return resultado


## Lo mismo que pesar() con el mapa entero, recién abierto.
func _pesar_todo() -> void:
	var rotas := _mapa.rompibles()
	var i := rotas.find(1)
	while i != -1:
		var cerca := Rect2i(i % _mapa.ancho, i / _mapa.ancho, 1, 1).grow(1).intersection(_rejilla.region)
		for y in range(cerca.position.y, cerca.end.y):
			for x in range(cerca.position.x, cerca.end.x):
				var celda := Vector2i(x, y)
				if not _pesadas.has(celda):
					_pesadas[celda] = true
					_rejilla.set_point_weight_scale(celda, PESO_AL_APLASTAR)
		i = rotas.find(1, i + 1) if i + 1 < rotas.size() else -1


func _se_pisa(celda: Vector2i) -> bool:
	if _base:
		if not _mapa.contiene(celda) or _mapa.estorba_a_vehiculos(celda):
			return false
		return _base._despejadas[celda.y * _mapa.ancho + celda.x] == 1 or (_aplasta and _cabe_rompiendo(celda))
	return _mapa.es_transitable(celda)


## Si a un tanque ahí solo le estorba lo que puede romper.
func _cabe_rompiendo(celda: Vector2i) -> bool:
	for y in range(-1, 2):
		for x in range(-1, 2):
			var vecina := celda + Vector2i(x, y)
			if not _mapa.es_transitable(vecina) and not (_mapa.contiene(vecina) and _mapa.rompible(vecina) and not _mapa.esta_cerrada(vecina)):
				return false
	return true


func _hay_que_romper(celda: Vector2i) -> bool:
	for y in range(-1, 2):
		for x in range(-1, 2):
			var vecina := celda + Vector2i(x, y)
			if _mapa.contiene(vecina) and _mapa.rompible(vecina):
				return true
	return false


## Si ahí un tanque va abriéndose paso.
func es_pesada(punto: Vector2) -> bool:
	return _pesadas.has(Vector2i(punto.floor()))


func _revisar_despejadas(region: Rect2i) -> void:
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var libre := 1
			for j in range(-1, 2):
				for i in range(-1, 2):
					if zona(Vector2i(x + i, y + j)) == 0:
						libre = 0
			_despejadas[y * _mapa.ancho + x] = libre


func _anillo(centro: Vector2i, radio: int) -> Array[Vector2i]:
	if radio == 0:
		return [centro]
	var celdas: Array[Vector2i] = []
	for i in range(-radio, radio):
		celdas.append(centro + Vector2i(i, -radio))
		celdas.append(centro + Vector2i(radio, i))
		celdas.append(centro + Vector2i(-i, radio))
		celdas.append(centro + Vector2i(-radio, -i))
	return celdas


func _distancia_al_mapa(celda: Vector2i) -> int:
	var dentro := celda.clamp(Vector2i.ZERO, Vector2i(_mapa.ancho - 1, _mapa.alto - 1))
	return maxi(absi(celda.x - dentro.x), absi(celda.y - dentro.y)) + 1
