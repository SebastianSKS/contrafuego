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

var ancho: int
var alto: int
var inicio_jugador: Vector2i
var inicio_enemigo: Vector2i
var _celdas: PackedByteArray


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
	var mapa := MapaSim.new()
	mapa.ancho = datos.filas[0].length()
	mapa.alto = datos.filas.size()
	mapa.inicio_jugador = datos.inicio_jugador
	mapa.inicio_enemigo = datos.inicio_enemigo
	mapa._celdas.resize(mapa.ancho * mapa.alto)
	for y in mapa.alto:
		for x in mapa.ancho:
			mapa._celdas[y * mapa.ancho + x] = SIMBOLOS[datos.filas[y][x]]
	return mapa


func contiene(celda: Vector2i) -> bool:
	return celda.x >= 0 and celda.y >= 0 and celda.x < ancho and celda.y < alto


func tipo(celda: Vector2i) -> Celda:
	return _celdas[celda.y * ancho + celda.x] as Celda


## Fuera del mapa nada es transitable.
func es_transitable(celda: Vector2i) -> bool:
	return contiene(celda) and tipo(celda) in TRANSITABLES
