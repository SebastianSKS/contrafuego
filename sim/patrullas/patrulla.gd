class_name Patrulla
extends RefCounted
## Una zona que un grupo registra casa por casa. La mueve Patrullas.

var id: int
var bando: int
var centro: Vector2
var radio: float
## Paradas ya registradas en esta vuelta: ids de casas y puntos del recorrido.
var revisadas: PackedInt32Array = []
## Veces que ya registraron la zona completa.
var vueltas := 0
## Casas a las que de verdad entraron en esta vuelta.
var limpias := 0
var siguiente_equipo := 1
## Por número de equipo: {parada, paso, desde, tope, entran}. Los tiempos, en ticks.
var equipos := {}


func estado() -> Array:
	return [id, bando, centro, radio, revisadas, vueltas, limpias, siguiente_equipo, equipos]
