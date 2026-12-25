class_name MapaSim
extends RefCounted
## Terreno de la partida: una rejilla de celdas de 1 metro. Solo datos.
## La celda (x, y) ocupa el cuadrado que va de (x, y) a (x + 1, y + 1).

enum Celda { SUELO, CAMINO, PUENTE, AGUA, MURO_BAJO, MURO_ALTO, EDIFICIO, ARBOL }

const SIMBOLOS: Dictionary[String, Celda] = {
	".": Celda.SUELO,
	"=": Celda.CAMINO,
	"P": Celda.PUENTE,
	"~": Celda.AGUA,
	"+": Celda.MURO_BAJO,
	"#": Celda.MURO_ALTO,
	"B": Celda.EDIFICIO,
	"T": Celda.ARBOL,
}
const TRANSITABLES: Array[Celda] = [Celda.SUELO, Celda.CAMINO, Celda.PUENTE]
const OPACAS: Array[Celda] = [Celda.MURO_ALTO, Celda.EDIFICIO, Celda.ARBOL]

var ancho: int
var alto: int
var inicio_jugador: Vector2i
var inicio_enemigo: Vector2i
var _celdas: PackedByteArray
## 1 donde la celda tapa la vista y las balas.
var _opacas: PackedByteArray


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
	mapa._celdas.resize(mapa.ancho * mapa.alto)
	mapa._opacas.resize(mapa.ancho * mapa.alto)
	for y in mapa.alto:
		for x in mapa.ancho:
			var celda := SIMBOLOS[datos.filas[y][x]]
			mapa._celdas[y * mapa.ancho + x] = celda
			mapa._opacas[y * mapa.ancho + x] = 1 if celda in OPACAS else 0
	return mapa


func contiene(celda: Vector2i) -> bool:
	return celda.x >= 0 and celda.y >= 0 and celda.x < ancho and celda.y < alto


func tipo(celda: Vector2i) -> Celda:
	return _celdas[celda.y * ancho + celda.x] as Celda


## Fuera del mapa nada es transitable.
func es_transitable(celda: Vector2i) -> bool:
	return contiene(celda) and tipo(celda) in TRANSITABLES


## Si nada tapa la recta entre dos puntos. Revisa todas las celdas que toca,
## así que ni la vista ni una bala pasan por la esquina de un muro.
func vista_libre(desde: Vector2, hasta: Vector2) -> bool:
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
	var pasos := absi(fin_x - x) + absi(fin_y - y)
	while true:
		if _tapa(x, y):
			return false
		if pasos <= 0:
			return true
		if pasos > 1 and absf(cruce_x - cruce_y) < 0.00001:
			# Pasa justo por una esquina: cuentan las dos celdas vecinas, para que
			# el resultado sea el mismo mirando desde cualquiera de los dos lados.
			if _tapa(x + paso_x, y) or _tapa(x, y + paso_y):
				return false
			x += paso_x
			y += paso_y
			cruce_x += salto_x
			cruce_y += salto_y
			pasos -= 2
		elif cruce_x < cruce_y:
			x += paso_x
			cruce_x += salto_x
			pasos -= 1
		else:
			y += paso_y
			cruce_y += salto_y
			pasos -= 1
	return true


func tapa_vista(celda: Vector2i) -> bool:
	return _tapa(celda.x, celda.y)


func _tapa(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= ancho or y >= alto or _opacas[y * ancho + x] == 1
