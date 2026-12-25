class_name Orden
extends RefCounted
## Única forma de cambiar la simulación, para el jugador y para la computadora.
## Se puede convertir a texto: sirve para repetir partidas y, más adelante, para red.

enum Tipo { MOVER, ALTO }

var tipo: Tipo
var bando: int
var unidades: PackedInt32Array
var destino: Vector2
## Si es verdadero, se cumple después de lo que la unidad ya tenía pendiente.
var encadenar: bool


static func mover(de_bando: int, ids: PackedInt32Array, a: Vector2, encadenada := false) -> Orden:
	var orden := new()
	orden.tipo = Tipo.MOVER
	orden.bando = de_bando
	orden.unidades = ids
	orden.destino = a
	orden.encadenar = encadenada
	return orden


static func alto(de_bando: int, ids: PackedInt32Array) -> Orden:
	var orden := new()
	orden.tipo = Tipo.ALTO
	orden.bando = de_bando
	orden.unidades = ids
	return orden


func a_diccionario() -> Dictionary:
	return {tipo = tipo, bando = bando, unidades = unidades, destino = destino, encadenar = encadenar}


static func desde_diccionario(datos: Dictionary) -> Orden:
	var orden := new()
	orden.tipo = datos.tipo
	orden.bando = datos.bando
	orden.unidades = datos.unidades
	orden.destino = datos.destino
	orden.encadenar = datos.encadenar
	return orden
