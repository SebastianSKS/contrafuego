class_name Seleccion
extends RefCounted
## Qué unidades están elegidas y los grupos guardados con Ctrl + número.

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
	sumar(nuevas)


func sumar(nuevas: PackedInt32Array) -> void:
	for id in nuevas:
		_elegidas[id] = true


## Quita la unidad si estaba elegida; si no, la agrega.
func alternar(id: int) -> void:
	if not _elegidas.erase(id):
		_elegidas[id] = true


## La unidad murió: sale de la selección y de los grupos.
func olvidar(id: int) -> void:
	_elegidas.erase(id)
	for numero in _grupos:
		var miembros := _grupos[numero]
		miembros.erase(id)
		_grupos[numero] = miembros


func guardar_grupo(numero: int) -> void:
	_grupos[numero] = ids()


func grupo(numero: int) -> PackedInt32Array:
	return _grupos.get(numero, PackedInt32Array())
