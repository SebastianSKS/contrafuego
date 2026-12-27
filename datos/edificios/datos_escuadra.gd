class_name DatosEscuadra
extends Resource
## Varios soldados que se piden juntos y salen formados. Agregar una es crear un .tres
## en datos/escuadras/ y ponerla en su edificio.

## Lo que se paga y lo que se tarda, contra pedirlos uno por uno.
const DESCUENTO := 0.9
const PRISA := 0.5

@export var nombre: String
## Para qué sirve, en una frase.
@export var descripcion := ""
## El primero la manda y pone el retrato.
@export var miembros: Array[DatosUnidad]


func costo() -> int:
	return roundi(miembros.reduce(func(suma: float, m: DatosUnidad) -> float: return suma + m.costo, 0.0) * DESCUENTO / 5.0) * 5


func duracion() -> float:
	return miembros.reduce(func(suma: float, m: DatosUnidad) -> float: return suma + m.duracion, 0.0) * PRISA
