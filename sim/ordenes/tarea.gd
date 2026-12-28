class_name Tarea
extends RefCounted
## Lo que una unidad está haciendo o tiene pendiente por orden de alguien.

var tipo: Orden.Tipo
## Para ATACAR es el último lugar donde se vio al objetivo.
var destino: Vector2
## Para BOMBARDEAR y SUPRIMIR, los tiros que ya hizo. Para LANZAR, cuál: ver Granadas.
var objetivo := 0
## Perdió de vista al objetivo y va a donde lo vio por última vez.
var buscando := false
## Dejó su ruta un momento para combatir a cubierto. Después la retoma.
var desviada := false
## Hacia dónde debe quedar al terminar. Vector2.ZERO si da igual.
var frente := Vector2.ZERO
## Al avanzar, el número que comparten los que recibieron la misma orden. Ver Compas.
var grupo := 0


func _init(que: Orden.Tipo, donde: Vector2, a_quien := 0) -> void:
	tipo = que
	destino = donde
	objetivo = a_quien


func resumen() -> Array:
	return [tipo, destino, objetivo, buscando, desviada, frente, grupo]
