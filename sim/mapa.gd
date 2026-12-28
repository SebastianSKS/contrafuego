class_name MapaSim
extends RefCounted
## Terreno de la partida: una rejilla de celdas de 1 metro. Solo datos.
## La celda (x, y) ocupa el cuadrado que va de (x, y) a (x + 1, y + 1).

enum Celda { SUELO, CAMINO, PUENTE, AGUA, MURO_BAJO, MURO_ALTO, EDIFICIO, ARBOL, ESCOMBRO, PATIO, ASFALTO, ESTORBO,
	## Un puente caído y un árbol caído. No vienen en los mapas: salen de Destrozos.
	VADO, TRONCO,
	## Agua congelada. Sale del agua de un mapa con nieve.
	HIELO }

const SIMBOLOS: Dictionary[String, Celda] = {
	".": Celda.SUELO,
	"=": Celda.CAMINO,
	"P": Celda.PUENTE,
	"~": Celda.AGUA,
	"+": Celda.MURO_BAJO,
	"#": Celda.MURO_ALTO,
	"B": Celda.EDIFICIO,
	"T": Celda.ARBOL,
	",": Celda.PATIO,
	":": Celda.ASFALTO,
	"X": Celda.ESTORBO,
}
const TRANSITABLES: Array[Celda] = [Celda.SUELO, Celda.CAMINO, Celda.PUENTE, Celda.ESCOMBRO,
	Celda.PATIO, Celda.ASFALTO, Celda.VADO, Celda.TRONCO, Celda.HIELO]
## Se pisa, pero ahí no se construye.
const ESTORBADAS: Array[Celda] = [Celda.ESCOMBRO, Celda.VADO, Celda.TRONCO, Celda.HIELO]
## Parte de su velocidad a la que se cruza un puente caído.
const FRENO_VADO := 0.45
## Y el hielo, y el campo nevado.
const FRENO_HIELO := 0.6
const FRENO_NIEVE := 0.88
const OPACAS: Array[Celda] = [Celda.MURO_ALTO, Celda.EDIFICIO, Celda.ARBOL, Celda.ESTORBO]
## La trinchera cubre por los cuatro lados a quien está dentro.
enum Cobertura { NINGUNA, BAJA, TRINCHERA, ALTA }
## Fracción de los impactos que evita cada cobertura.
const PROTECCION: Array[float] = [0.0, 0.5, 0.65, 0.75]
## Los cuatro lados de una celda.
const LADOS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
## Coseno del ángulo máximo, 60°, entre la cobertura y el tirador.
const ANGULO_CUBIERTO := 0.5
## Desde más cerca que esto se dispara por encima del parapeto.
const DISTANCIA_SIN_COBERTURA := 2.0
## Metros a los que se distingue a alguien dentro del humo.
const VISION_EN_HUMO := 3.0

var ancho: int
var alto: int
var inicio_jugador: Vector2i
var inicio_enemigo: Vector2i
var puesto_jugador: Vector2i
var puesto_enemigo: Vector2i
## Las casas del pueblo, tal como venían en el mapa.
var casas: Array[Rect2i] = []
var nieve := false
var _celdas: PackedByteArray
## 1 donde la celda tapa la vista y las balas.
var _opacas: PackedByteArray
## Cobertura que da cada lado de cada celda, en el orden de LADOS.
var _coberturas: PackedByteArray
## 1 en el escombro y en las celdas que lo tocan: ahí no cabe un vehículo.
var _junto_a_escombro: PackedByteArray
## 1 en los muros, costales y árboles que se pueden romper. Los contenedores no.
var _rompibles: PackedByteArray
## --- Defensas de los ingenieros ---
## Parte de su velocidad a la que se cruza cada celda.
var _frenos: PackedFloat32Array
## Lo mismo para los vehículos. Vacía mientras nadie ponga con qué frenarlos.
var _frenos_de_vehiculo: Dictionary[Vector2i, float] = {}
## 1 donde hay costales y 1 donde hay trinchera.
var _parapetos: PackedByteArray
var _zanjas: PackedByteArray
## Nubes de humo: x, y y radio. Las pone Granadas.
var humos: PackedVector3Array = []
## --- Modo por zonas ---
## De qué zona es cada celda y, por zona, 1 si está cerrada: ahí nadie pone un pie. Vacías en los demás modos.
var zona_de: PackedByteArray = []
var zonas_cerradas: PackedByteArray = []


## Devuelve los problemas del mapa. Una lista vacía significa que es válido.
static func problemas_de(datos: DatosMapa) -> PackedStringArray:
	var problemas: PackedStringArray = []
	if datos.filas.is_empty() or datos.filas[0].is_empty():
		problemas.append("El mapa no tiene celdas")
		return problemas
	var largo := datos.filas[0].length()
	for y in datos.filas.size():
		if datos.filas[y].length() != largo:
			problemas.append("La fila %d mide %d y debería medir %d" % [y, datos.filas[y].length(), largo])
		for simbolo in datos.filas[y]:
			if not SIMBOLOS.has(simbolo):
				problemas.append("Símbolo desconocido '%s' en la fila %d" % [simbolo, y])
	if not problemas.is_empty():
		return problemas
	for inicio: Vector2i in [datos.inicio_jugador, datos.inicio_enemigo]:
		if not Rect2i(0, 0, largo, datos.filas.size()).has_point(inicio):
			problemas.append("El inicio %s está fuera del mapa" % inicio)
		elif not SIMBOLOS[datos.filas[inicio.y][inicio.x]] in TRANSITABLES:
			problemas.append("El inicio %s está sobre un obstáculo" % inicio)
	return problemas


## Crea el mapa. Con datos inválidos devuelve null; usa problemas_de() para saber por qué.
static func desde_datos(datos: DatosMapa) -> MapaSim:
	if not problemas_de(datos).is_empty():
		return null
	var mapa := new()
	mapa.ancho = datos.filas[0].length()
	mapa.alto = datos.filas.size()
	mapa.inicio_jugador = datos.inicio_jugador
	mapa.inicio_enemigo = datos.inicio_enemigo
	mapa.puesto_jugador = datos.puesto_jugador
	mapa.puesto_enemigo = datos.puesto_enemigo
	mapa._celdas.resize(mapa.ancho * mapa.alto)
	mapa._opacas.resize(mapa.ancho * mapa.alto)
	# Los símbolos caben en un byte: se traducen con una tabla.
	var tipos: PackedByteArray = []
	var opacos: PackedByteArray = []
	tipos.resize(256)
	opacos.resize(256)
	for simbolo in SIMBOLOS:
		tipos[simbolo.unicode_at(0)] = SIMBOLOS[simbolo]
		opacos[simbolo.unicode_at(0)] = int(SIMBOLOS[simbolo] in OPACAS)
	mapa.nieve = datos.nieve
	if datos.nieve:
		tipos["~".unicode_at(0)] = Celda.HIELO
	var letras := "".join(datos.filas).to_ascii_buffer()
	for i in letras.size():
		mapa._celdas[i] = tipos[letras[i]]
		mapa._opacas[i] = opacos[letras[i]]
	mapa._frenos.resize(mapa.ancho * mapa.alto)
	mapa._frenos.fill(1.0)
	if datos.nieve:
		for i in mapa._celdas.size():
			if mapa._celdas[i] == Celda.HIELO:
				mapa._frenos[i] = FRENO_HIELO
	mapa._parapetos.resize(mapa.ancho * mapa.alto)
	mapa._zanjas.resize(mapa.ancho * mapa.alto)
	mapa._coberturas.resize(mapa.ancho * mapa.alto * 4)
	mapa._marcar_coberturas_de_todo()
	mapa._junto_a_escombro.resize(mapa.ancho * mapa.alto)
	mapa.casas = mapa.rectangulos(Celda.EDIFICIO)
	mapa._rompibles.resize(mapa.ancho * mapa.alto)
	for tipo_muro: Celda in [Celda.MURO_BAJO, Celda.MURO_ALTO]:
		for zona in mapa.rectangulos(tipo_muro):
			if mini(zona.size.x, zona.size.y) == 1:
				for y in range(zona.position.y, zona.end.y):
					for x in range(zona.position.x, zona.end.x):
						mapa._rompibles[y * mapa.ancho + x] = 1
	var arbol := mapa._celdas.find(Celda.ARBOL)
	while arbol != -1:
		mapa._rompibles[arbol] = 1
		arbol = mapa._celdas.find(Celda.ARBOL, arbol + 1) if arbol + 1 < mapa._celdas.size() else -1
	return mapa


## Junta las celdas de un tipo en rectángulos sin solaparse. Así una casa es una
## sola cosa y no decenas de celdas.
func rectangulos(de_tipo: Celda) -> Array[Rect2i]:
	var libres := _donde([de_tipo])
	var resultado: Array[Rect2i] = []
	var i := libres.find(1)
	while i != -1:
		var x := i % ancho
		var y := i / ancho
		var fin := libres.find(0, i)
		var largo := mini(fin - i if fin != -1 else libres.size() - i, ancho - x)
		var fondo := 1
		while y + fondo < alto and libres.slice(i + fondo * ancho, i + fondo * ancho + largo).count(1) == largo:
			fondo += 1
		for j in fondo:
			for k in largo:
				libres[i + j * ancho + k] = 0
		resultado.append(Rect2i(x, y, largo, fondo))
		i = libres.find(1, i)
	return resultado


## 1 en cada celda que sea de uno de esos tipos.
func _donde(tipos: Array[Celda]) -> PackedByteArray:
	var es: PackedByteArray = []
	es.resize(Celda.size())
	for cual in tipos:
		es[cual] = 1
	var resultado: PackedByteArray = []
	resultado.resize(_celdas.size())
	for i in _celdas.size():
		resultado[i] = es[_celdas[i]]
	return resultado


## 1 donde se puede caminar. Es es_transitable() de todo el mapa.
func pisables() -> PackedByteArray:
	return _sin_cerradas(_donde(TRANSITABLES))


func _sin_cerradas(celdas: PackedByteArray) -> PackedByteArray:
	if zonas_cerradas.has(1):
		for i in celdas.size():
			if zonas_cerradas[zona_de[i]]:
				celdas[i] = 0
	return celdas


## Si es de una zona que todavía no se desbloquea.
func esta_cerrada(celda: Vector2i) -> bool:
	return not zonas_cerradas.is_empty() and contiene(celda) and zonas_cerradas[zona_de[celda.y * ancho + celda.x]] == 1


## 1 donde hay algo en pie que se puede romper. Es rompible() de todo el mapa.
func rompibles() -> PackedByteArray:
	var resultado := _donde([Celda.MURO_BAJO, Celda.MURO_ALTO, Celda.ARBOL])
	var i := resultado.find(1)
	while i != -1:
		resultado[i] = _rompibles[i]
		i = resultado.find(1, i + 1) if i + 1 < resultado.size() else -1
	return _sin_cerradas(resultado)


## 1 donde el escombro o un vado cierran el paso a los vehículos.
func estorbos_de_vehiculo() -> PackedByteArray:
	var resultado := _junto_a_escombro.duplicate()
	for cual: Celda in [Celda.VADO, Celda.HIELO]:
		var i := _celdas.find(cual)
		while i != -1:
			resultado[i] = 1
			i = _celdas.find(cual, i + 1) if i + 1 < _celdas.size() else -1
	return resultado


## Las celdas con un muro bajo en pie, como lugares en la rejilla.
func muros_bajos() -> PackedInt32Array:
	var lugares: PackedInt32Array = []
	var i := _celdas.find(Celda.MURO_BAJO)
	while i != -1:
		lugares.append(i)
		i = _celdas.find(Celda.MURO_BAJO, i + 1) if i + 1 < _celdas.size() else -1
	return lugares


## Quita un edificio destruido: sus celdas vuelven a ser suelo.
func despejar(zona: Rect2i) -> void:
	_llenar(zona, Celda.SUELO)


## Levanta un edificio en esas celdas. Quien lo llame debe comprobar que estén libres.
func edificar(zona: Rect2i) -> void:
	_llenar(zona, Celda.EDIFICIO)


## Una casa se cae: ya no tapa nada y se puede pisar.
func derrumbar(zona: Rect2i) -> void:
	_llenar(zona, Celda.ESCOMBRO)
	var alrededor := zona.grow(1).intersection(Rect2i(0, 0, ancho, alto))
	for y in range(alrededor.position.y, alrededor.end.y):
		for x in range(alrededor.position.x, alrededor.end.x):
			_junto_a_escombro[y * ancho + x] = 1


## Si es un muro, unos costales o un árbol en pie que se puede romper.
func rompible(celda: Vector2i) -> bool:
	var i := celda.y * ancho + celda.x
	return _rompibles[i] == 1 and _celdas[i] in [Celda.MURO_BAJO, Celda.MURO_ALTO, Celda.ARBOL]


## Cambia una sola celda.
func cambiar(celda: Vector2i, a: Celda) -> void:
	_frenos[celda.y * ancho + celda.x] = FRENO_VADO if a == Celda.VADO else 1.0
	_llenar(Rect2i(celda, Vector2i.ONE), a)


## Pone una defensa terminada en esas celdas. Con null la quita.
func fortificar(zona: Rect2i, datos: DatosDefensa) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			_frenos[y * ancho + x] = datos.freno if datos else 1.0
			_parapetos[y * ancho + x] = int(datos != null and datos.parapeto)
			_zanjas[y * ancho + x] = int(datos != null and datos.zanja)
	_marcar_coberturas(zona.grow(1).intersection(Rect2i(0, 0, ancho, alto)))


## Parte de su velocidad a la que se puede cruzar esa celda.
func freno(celda: Vector2i) -> float:
	return _frenos[celda.y * ancho + celda.x]


## Lo mismo, contando la nieve. No se usa para trazar rutas: es casi igual en todo el campo.
func freno_al_andar(celda: Vector2i) -> float:
	return freno(celda) * (FRENO_NIEVE if nieve and tipo(celda) == Celda.SUELO else 1.0)


## Con 1 deja de frenarlos.
func frenar_vehiculos(celda: Vector2i, cuanto: float) -> void:
	if cuanto < 1.0:
		_frenos_de_vehiculo[celda] = cuanto
	else:
		_frenos_de_vehiculo.erase(celda)


func freno_de_vehiculos(celda: Vector2i) -> float:
	return _frenos_de_vehiculo.get(celda, 1.0)


func es_zanja(celda: Vector2i) -> bool:
	return contiene(celda) and _zanjas[celda.y * ancho + celda.x] == 1


## Si el escombro impide que un vehículo pase por esa celda.
func estorba_a_vehiculos(celda: Vector2i) -> bool:
	return tipo(celda) in [Celda.VADO, Celda.HIELO] or _junto_a_escombro[celda.y * ancho + celda.x] == 1


func _llenar(zona: Rect2i, celda: Celda) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			_celdas[y * ancho + x] = celda
			_opacas[y * ancho + x] = 1 if celda in OPACAS else 0
	_marcar_coberturas(zona.grow(1).intersection(Rect2i(0, 0, ancho, alto)))


func contiene(celda: Vector2i) -> bool:
	return celda.x >= 0 and celda.y >= 0 and celda.x < ancho and celda.y < alto


func tipo(celda: Vector2i) -> Celda:
	return _celdas[celda.y * ancho + celda.x] as Celda


## Si esa zona es terreno firme y libre: se puede pisar y no hay escombro ni troncos.
func esta_despejado(zona: Rect2i) -> bool:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			if not es_transitable(Vector2i(x, y)) or tipo(Vector2i(x, y)) in ESTORBADAS:
				return false
	return true


## Fuera del mapa y en una zona cerrada nada es transitable.
func es_transitable(celda: Vector2i) -> bool:
	return contiene(celda) and tipo(celda) in TRANSITABLES and not esta_cerrada(celda)


## Si hay una nube de humo entre dos puntos. De muy cerca se ve a pesar de él.
func hay_humo(desde: Vector2, hasta: Vector2) -> bool:
	if desde.distance_squared_to(hasta) <= VISION_EN_HUMO * VISION_EN_HUMO:
		return false
	for nube in humos:
		var centro := Vector2(nube.x, nube.y)
		if Geometry2D.get_closest_point_to_segment(centro, desde, hasta).distance_squared_to(centro) < nube.z * nube.z:
			return true
	return false


## Si nada tapa la recta entre dos puntos. Revisa todas las celdas que toca,
## así que ni la vista ni una bala pasan por la esquina de un muro.
func vista_libre(desde: Vector2, hasta: Vector2) -> bool:
	if humos and hay_humo(desde, hasta):
		return false
	var x := floori(desde.x)
	var y := floori(desde.y)
	var fin_x := floori(hasta.x)
	var fin_y := floori(hasta.y)
	var tramo := hasta - desde
	var paso_x := 1 if tramo.x > 0.0 else -1
	var paso_y := 1 if tramo.y > 0.0 else -1
	# Fracción de la recta en la que se cruza la siguiente línea de la rejilla.
	var cruce_x := INF if tramo.x == 0.0 else (x + maxi(paso_x, 0) - desde.x) / tramo.x
	var cruce_y := INF if tramo.y == 0.0 else (y + maxi(paso_y, 0) - desde.y) / tramo.y
	var salto_x := INF if tramo.x == 0.0 else absf(1.0 / tramo.x)
	var salto_y := INF if tramo.y == 0.0 else absf(1.0 / tramo.y)
	if _tapa(x, y) or _tapa(fin_x, fin_y):
		return false
	# Entre dos puntos del mapa la recta no se sale: aquí ya no hace falta revisarlo.
	# Se llama miles de veces por segundo, por eso no usa funciones auxiliares.
	var celda := y * ancho + x
	var paso_fila := paso_y * ancho
	var pasos := absi(fin_x - x) + absi(fin_y - y)
	while pasos > 0:
		if pasos > 1 and absf(cruce_x - cruce_y) < 0.00001:
			# Pasa justo por una esquina: cuentan las dos celdas vecinas, para que
			# el resultado sea el mismo mirando desde cualquiera de los dos lados.
			if _opacas[celda + paso_x] or _opacas[celda + paso_fila]:
				return false
			celda += paso_x + paso_fila
			cruce_x += salto_x
			cruce_y += salto_y
			pasos -= 2
		elif cruce_x < cruce_y:
			celda += paso_x
			cruce_x += salto_x
			pasos -= 1
		else:
			celda += paso_fila
			cruce_y += salto_y
			pasos -= 1
		if _opacas[celda]:
			return false
	return true


## La primera celda que tapa la recta, o "hasta" si no hay ninguna. Más lenta que
## vista_libre(): es para preguntas sueltas.
func primer_obstaculo(desde: Vector2, hasta: Vector2) -> Vector2i:
	var pasos := ceili(desde.distance_to(hasta) / 0.1)
	for i in pasos:
		var celda := Vector2i(desde.lerp(hasta, float(i) / pasos).floor())
		if tapa_vista(celda):
			return celda
	return Vector2i(hasta.floor())


func _marcar_coberturas(zona: Rect2i) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			for lado in 4:
				_coberturas[(y * ancho + x) * 4 + lado] = maxi(_cobertura_de(Vector2i(x, y) + LADOS[lado]),
					Cobertura.TRINCHERA if _zanjas[y * ancho + x] else Cobertura.NINGUNA)


## Lo mismo con el mapa entero recién abierto: solo mira lo que cubre, que es poco.
func _marcar_coberturas_de_todo() -> void:
	for lado in 4:
		# Lo que hay de este lado de una celda es esa celda vista desde el opuesto.
		var hacia := LADOS[lado]
		for i in _celdas.size():
			if not _opacas[i] and _celdas[i] != Celda.MURO_BAJO:
				continue
			var vecina := Vector2i(i % ancho, i / ancho) - hacia
			if contiene(vecina):
				_coberturas[(vecina.y * ancho + vecina.x) * 4 + lado] = Cobertura.ALTA if _opacas[i] else Cobertura.BAJA


## Lo que da estar parado junto a esa celda.
func _cobertura_de(celda: Vector2i) -> Cobertura:
	if not contiene(celda):
		return Cobertura.NINGUNA
	if tapa_vista(celda):
		return Cobertura.ALTA
	return Cobertura.BAJA if tipo(celda) in [Celda.MURO_BAJO, Celda.ESCOMBRO, Celda.TRONCO] \
		or _parapetos[celda.y * ancho + celda.x] else Cobertura.NINGUNA


## Cobertura que hay en un lado de la celda. "lado" es un índice de LADOS.
func cobertura(celda: Vector2i, lado: int) -> Cobertura:
	return _coberturas[(celda.y * ancho + celda.x) * 4 + lado] as Cobertura


## La mejor cobertura de la celda, sin importar hacia dónde protege.
func mejor_cobertura(celda: Vector2i) -> Cobertura:
	var mejor := Cobertura.NINGUNA
	for lado in 4:
		mejor = maxi(mejor, cobertura(celda, lado)) as Cobertura
	return mejor


## Fracción de impactos que evita la cobertura contra ese tirador. Solo protege
## el lado que tapa: quien dispara de costado o por detrás la anula.
func proteccion(lugar: Vector2, tirador: Vector2) -> float:
	var hacia := tirador - lugar
	var distancia := hacia.length()
	if distancia < DISTANCIA_SIN_COBERTURA:
		return 0.0
	hacia /= distancia
	var celda := Vector2i(lugar.floor())
	var mejor := 0
	for lado in 4:
		if hacia.dot(LADOS[lado]) >= ANGULO_CUBIERTO:
			mejor = maxi(mejor, cobertura(celda, lado))
	return PROTECCION[mejor]


func tapa_vista(celda: Vector2i) -> bool:
	return _tapa(celda.x, celda.y)


func _tapa(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= ancho or y >= alto or _opacas[y * ancho + x] == 1
