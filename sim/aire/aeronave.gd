class_name Aeronave
extends Volador
## Un avión o un helicóptero en el aire. Lo mueve Aviacion.

var datos: DatosAereo
## El centro de la franja que va a bombardear o el lugar que va a cuidar.
var destino: Vector2
## Hacia dónde vuela.
var rumbo := Vector2.RIGHT
## Bombas que ya soltó.
var soltadas := 0
## Hasta este tick se queda sobre su lugar. 0 mientras no llega.
var hasta := 0
var regresa := false
## Contra quién dispara: una unidad, o un edificio si es negativo.
var objetivo := 0
var listo_en := 0
var disparos_restantes := 0
