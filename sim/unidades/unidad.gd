class_name Unidad
extends RefCounted
## Estado de una unidad. No decide nada: eso lo hace Simulacion.

var id: int
var bando: int
var datos: DatosUnidad
var posicion: Vector2
## Posición en el tick anterior, para que el dibujo se mueva suave entre ticks.
var posicion_anterior: Vector2
var mirando := Vector2(0, -1)
## Puntos que faltan por recorrer. El primero es el siguiente.
var ruta: PackedVector2Array
## Destinos encadenados que siguen a la ruta actual.
var pendientes: PackedVector2Array


func se_mueve() -> bool:
	return not ruta.is_empty()


## Dónde terminará cuando cumpla todo lo que tiene ordenado.
func destino_final() -> Vector2:
	if not pendientes.is_empty():
		return pendientes[-1]
	return ruta[-1] if se_mueve() else posicion
