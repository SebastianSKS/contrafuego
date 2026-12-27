class_name Defensa
extends RefCounted
## Una línea de costales, alambre, minas o trinchera, terminada o en obra.

var id: int
var bando: int
var datos: DatosDefensa
var zona: Rect2i
var vida: float
## Ticks de trabajo que lleva. Uno con rango suma más de uno por tick.
var trabajo := 0.0
## Ticks que alguien lleva quitándola.
var retiro := 0.0
## Si el bando contrario ya sabe que está ahí.
var descubierta := false
## El ingeniero que la empezó: suyo es el mérito de lo que hagan sus minas.
var autor := 0
## Celdas donde queda una mina sin estallar.
var cargas: Array[Vector2i] = []
## Celdas de su zona que en una trinchera no se cavaron o ya se vinieron abajo.
var huecos: Array[Vector2i] = []


func avance() -> float:
	return minf(trabajo / (datos.duracion * Simulacion.TICKS_POR_SEGUNDO), 1.0)


func terminada() -> bool:
	return avance() >= 1.0


func centro() -> Vector2:
	return Vector2(zona.position) + Vector2(zona.size) / 2.0


func celdas() -> Array[Vector2i]:
	var suyas: Array[Vector2i] = []
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			if not huecos.has(Vector2i(x, y)):
				suyas.append(Vector2i(x, y))
	return suyas


func ocupa(celda: Vector2i) -> bool:
	return zona.has_point(celda) and not huecos.has(celda)


func distancia(lugar: Vector2) -> float:
	return lugar.distance_to(lugar.clamp(Vector2(zona.position), Vector2(zona.end)))


## Si ese bando sabe de ella.
func la_conoce(quien: int) -> bool:
	return quien == bando or descubierta
