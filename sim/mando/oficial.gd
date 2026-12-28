class_name Oficial
extends RefCounted
## Un comandante en su puesto. Decide Mando con los datos de quien lo ocupa.

## Lo que puede hacer sin preguntar: nada; mover la reserva; además, reclutar, pedir aviones y
## tomar pelotones que estén en calma.
enum Permiso { PREGUNTA, RESERVA, TODO }

var datos: DatosOficial
var bando := 0
## El edificio donde está. Si cae, muere con él.
var edificio := 0
var permiso := Permiso.RESERVA
## Llamadas que atendió y las que terminaron bien.
var atendidas := 0
var cumplidas := 0
## Tick desde el que puede volver a reclutar.
var recluta_en := 0


func resumen() -> Array:
	return [datos.resource_path, bando, edificio, permiso, atendidas, cumplidas, recluta_en]
