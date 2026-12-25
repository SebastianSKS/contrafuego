class_name Construccion
extends RefCounted
## Lo que comparten los edificios de los bandos y las casas del pueblo: ocupan
## celdas, no se mueven y se caen al quedarse sin vida.

## Lo que sobresale el punto al que se apunta, para que caiga fuera de la pared.
const FACHADA := 0.05

## Siempre negativo: así nunca se confunde con el de una unidad.
var id: int
var vida: float
var zona: Rect2i
## Último tick en que recibió daño.
var atacado_en := -1000


func centro() -> Vector2:
	return Vector2(zona.position) + Vector2(zona.size) / 2.0


## Punto de la fachada más próximo a ese lugar. A él se dispara y desde él se mide.
func fachada(desde: Vector2) -> Vector2:
	var borde := Rect2(zona).grow(FACHADA)
	return desde.clamp(borde.position, borde.end)


## Si un proyectil que llega a ese punto le pega.
func alcanzada_en(punto: Vector2) -> bool:
	return Rect2(zona).grow(FACHADA).has_point(punto)
