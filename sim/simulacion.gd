class_name Simulacion
extends RefCounted
## La partida. Avanza a pasos fijos y solo cambia mediante órdenes:
## con el mismo mapa y las mismas órdenes, el resultado es siempre igual.

const TICKS_POR_SEGUNDO := 20
const DURACION_TICK := 1.0 / TICKS_POR_SEGUNDO

var mapa: MapaSim
var rutas: BuscadorRutas
var tick := 0
var unidades: Array[Unidad] = []

var _por_id: Dictionary[int, Unidad] = {}
var _siguiente_id := 1
var _ordenes: Array[Orden] = []


func _init(mapa_de_partida: MapaSim) -> void:
	mapa = mapa_de_partida
	rutas = BuscadorRutas.new(mapa)


## Coloca una unidad en el lugar libre más cercano. Devuelve null si no hay ninguno.
func crear_unidad(datos: DatosUnidad, bando: int, cerca_de: Vector2) -> Unidad:
	var zona := rutas.zona(Vector2i(cerca_de.floor()))
	if zona == 0:
		return null
	var celda := rutas.celda_cercana(cerca_de, zona, _celdas_reservadas([]))
	if celda == BuscadorRutas.NINGUNA:
		return null
	var nueva := Unidad.new()
	nueva.id = _siguiente_id
	nueva.bando = bando
	nueva.datos = datos
	nueva.posicion = Vector2(celda) + Vector2(0.5, 0.5)
	nueva.posicion_anterior = nueva.posicion
	_siguiente_id += 1
	unidades.append(nueva)
	_por_id[nueva.id] = nueva
	return nueva


## Devuelve null si no existe.
func unidad(id: int) -> Unidad:
	return _por_id.get(id)


## La orden se aplica al empezar el siguiente tick, 50 ms después como máximo.
func ordenar(orden: Orden) -> void:
	_ordenes.append(orden)


## Dónde terminaría la unidad si se le ordena ir a ese punto. No cambia nada.
func destino_posible(id: int, punto: Vector2) -> Vector2:
	return _destino_libre(_por_id[id], punto, {})


func avanzar() -> void:
	for orden in _ordenes:
		_aplicar(orden)
	_ordenes.clear()
	for actual in unidades:
		_mover(actual)
	tick += 1


## Número que resume el estado. Dos partidas iguales dan la misma huella.
func huella() -> int:
	var estado: Array = [tick]
	for actual in unidades:
		estado.append_array([actual.id, actual.bando, actual.posicion, actual.mirando,
			actual.ruta, actual.pendientes])
	return hash(estado)


func _aplicar(orden: Orden) -> void:
	var obedecen: Array[Unidad] = []
	for id in orden.unidades:
		var candidata := unidad(id)
		# Nadie da órdenes a unidades del otro bando.
		if candidata and candidata.bando == orden.bando:
			obedecen.append(candidata)
	match orden.tipo:
		Orden.Tipo.ALTO:
			for actual in obedecen:
				actual.ruta.clear()
				actual.pendientes.clear()
		Orden.Tipo.MOVER:
			_ordenar_mover(obedecen, orden.destino, orden.encadenar)


## Cada unidad recibe un lugar propio: dos nunca terminan encimadas.
func _ordenar_mover(obedecen: Array[Unidad], punto: Vector2, encadenar: bool) -> void:
	var ocupadas := _celdas_reservadas(obedecen)
	for actual in obedecen:
		var destino := _destino_libre(actual, punto, ocupadas)
		ocupadas[Vector2i(destino.floor())] = true
		if encadenar and actual.se_mueve():
			actual.pendientes.append(destino)
		else:
			actual.pendientes.clear()
			actual.ruta = rutas.ruta(actual.posicion, destino)


func _destino_libre(para: Unidad, punto: Vector2, ocupadas: Dictionary[Vector2i, bool]) -> Vector2:
	var zona := rutas.zona(Vector2i(para.posicion.floor()))
	var celda := rutas.celda_cercana(punto, zona, ocupadas)
	return para.posicion if celda == BuscadorRutas.NINGUNA else rutas.acomodar(punto, celda)


func _celdas_reservadas(excepto: Array[Unidad]) -> Dictionary[Vector2i, bool]:
	var reservadas: Dictionary[Vector2i, bool] = {}
	for actual in unidades:
		if not actual in excepto:
			reservadas[Vector2i(actual.destino_final().floor())] = true
	return reservadas


func _mover(actual: Unidad) -> void:
	actual.posicion_anterior = actual.posicion
	var avance := actual.datos.velocidad * DURACION_TICK
	while avance > 0.0 and actual.se_mueve():
		var tramo := actual.ruta[0] - actual.posicion
		var largo := tramo.length()
		if largo > 0.001:
			actual.mirando = tramo / largo
		if largo > avance:
			actual.posicion += actual.mirando * avance
			return
		actual.posicion = actual.ruta[0]
		avance -= largo
		actual.ruta.remove_at(0)
		if not actual.se_mueve() and not actual.pendientes.is_empty():
			var siguiente := actual.pendientes[0]
			actual.pendientes.remove_at(0)
			actual.ruta = rutas.ruta(actual.posicion, siguiente)
