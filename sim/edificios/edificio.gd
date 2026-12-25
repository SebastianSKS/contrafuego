class_name Edificio
extends RefCounted
## Estado de un edificio. Ocupa celdas del mapa y no se mueve.

## Lo que sobresale el punto al que se apunta, para que caiga fuera de la pared.
const FACHADA := 0.05
const COLA_MAXIMA := 5

## Siempre negativo: así nunca se confunde con el de una unidad.
var id: int
var bando: int
var datos: DatosEdificio
var vida: float
var zona: Rect2i
## Último tick en que recibió daño.
var atacado_en := -1000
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


func centro() -> Vector2:
	return Vector2(zona.position) + Vector2(zona.size) / 2.0


## Punto de la fachada más próximo a ese lugar. A él se dispara y desde él se mide.
func fachada(desde: Vector2) -> Vector2:
	var borde := Rect2(zona).grow(FACHADA)
	return desde.clamp(borde.position, borde.end)
