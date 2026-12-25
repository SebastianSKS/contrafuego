class_name Edificio
extends Construccion
## Estado de un edificio de un bando.

const COLA_MAXIMA := 5

var bando: int
var datos: DatosEdificio
## Parte construida, de 0 a 1.
var avance := 1.0
## El rival ya lo vio alguna vez. Desde entonces sabe dónde está.
var descubierto := false
## Lo que falta reclutar, ya pagado: lugares en datos.recluta. Va primero el 0.
var cola: PackedInt32Array = []
## Parte lista del primero de la cola, de 0 a 1.
var avance_recluta := 0.0
## A dónde van los que salen de aquí. INF: se quedan junto a la puerta.
var reunion := Vector2.INF


func terminado() -> bool:
	return avance >= 1.0
