class_name Edificio
extends RefCounted
## Estado de un edificio. Ocupa celdas del mapa y no se mueve.

## Lo que sobresale el punto al que se apunta, para que caiga fuera de la pared.
const FACHADA := 0.05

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


func terminado() -> bool:
	return avance >= 1.0


func centro() -> Vector2:
	return Vector2(zona.position) + Vector2(zona.size) / 2.0


## Punto de la fachada más próximo a ese lugar. A él se dispara y desde él se mide.
func fachada(desde: Vector2) -> Vector2:
	var borde := Rect2(zona).grow(FACHADA)
	return desde.clamp(borde.position, borde.end)
