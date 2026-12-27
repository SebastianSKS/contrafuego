class_name Seleccion
extends RefCounted
## Qué unidades, o qué edificio, están elegidos y los grupos guardados con Ctrl + número.

## El jugador eligió algo.
signal eligio

## El edificio propio elegido, o 0. Nunca a la vez que unidades.
var edificio := 0

var _elegidas: Dictionary[int, bool] = {}
var _grupos: Dictionary[int, PackedInt32Array] = {}


func ids() -> PackedInt32Array:
	return PackedInt32Array(_elegidas.keys())


func contiene(id: int) -> bool:
	return _elegidas.has(id)


func esta_vacia() -> bool:
	return _elegidas.is_empty()


func elegir(nuevas: PackedInt32Array) -> void:
	_elegidas.clear()
	edificio = 0
	sumar(nuevas)
	if not nuevas.is_empty():
		eligio.emit()


func sumar(nuevas: PackedInt32Array) -> void:
	if not nuevas.is_empty():
		edificio = 0
	for id in nuevas:
		_elegidas[id] = true


func elegir_edificio(id: int) -> void:
	_elegidas.clear()
	edificio = id
	if id != 0:
		eligio.emit()


## Quita la unidad si estaba elegida; si no, la agrega.
func alternar(id: int) -> void:
	edificio = 0
	if not _elegidas.erase(id):
		_elegidas[id] = true


## Si ya estaban todas, las quita; si no, las agrega.
func alternar_juntas(cuales: PackedInt32Array) -> void:
	if Array(cuales).all(func(id: int) -> bool: return _elegidas.has(id)):
		edificio = 0
		for id in cuales:
			_elegidas.erase(id)
	else:
		sumar(cuales)


## La unidad murió o el edificio cayó: sale de la selección y de los grupos.
func olvidar(id: int) -> void:
	_elegidas.erase(id)
	if edificio == id:
		edificio = 0
	for numero in _grupos:
		var miembros := _grupos[numero]
		miembros.erase(id)
		_grupos[numero] = miembros


## Cayó herido: no obedece, pero si lo salvan sigue en sus grupos.
func soltar(id: int) -> void:
	_elegidas.erase(id)


func guardar_grupo(numero: int) -> void:
	_grupos[numero] = ids()


func grupo(numero: int) -> PackedInt32Array:
	return _grupos.get(numero, PackedInt32Array())


## Para guardar la partida.
func estado() -> Dictionary:
	return {elegidas = ids(), edificio = edificio, grupos = _grupos}


func restaurar(guardado: Dictionary) -> void:
	elegir(guardado.elegidas)
	edificio = guardado.edificio
	_grupos.assign(guardado.grupos)
