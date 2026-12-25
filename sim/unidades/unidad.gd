class_name Unidad
extends RefCounted
## Estado de una unidad. No decide nada: eso lo hacen Simulacion, Movimiento y Combate.

var id: int
var bando: int
var datos: DatosUnidad
var vida: float

## --- Movimiento ---
var posicion: Vector2
## Posición en el tick anterior, para que el dibujo se mueva suave entre ticks.
var posicion_anterior: Vector2
## Hacia dónde camina.
var mirando := Vector2(0, -1)
## Puntos que faltan por recorrer. El primero es el siguiente.
var ruta: PackedVector2Array
## La ruta todavía va celda por celda y espera turno para enderezarse.
var ruta_por_enderezar := false
## Lugar que cuida cuando está quieta. Si un aliado la empuja al pasar, regresa.
var puesto: Vector2
## Se detuvo con un alto, quizá pegada a otras: puede correr su puesto para acomodarse.
var puesto_flexible := false
## Segundos seguidos sin avanzar lo suficiente. Lo lleva Movimiento.
var atasco := 0
## Metros que le faltaban en la última revisión de atasco.
var faltaba := INF
## Se detuvo a disparar sin abandonar su ruta.
var plantada := false

## --- Órdenes ---
## Lo que hace ahora, o null si no tiene órdenes.
var tarea: Tarea
var pendientes: Array[Tarea] = []

## --- Combate ---
## A quién apunta. 0 si a nadie.
var objetivo := 0
var disparos_restantes := 0
## Tick a partir del cual puede volver a disparar.
var listo_en := 0
## Hasta este tick el bando rival sabe dónde está.
var visto_hasta := -1


func se_mueve() -> bool:
	return not ruta.is_empty()


func camina() -> bool:
	return not ruta.is_empty() and not plantada


## Dónde terminará cuando cumpla todo lo que tiene ordenado.
func destino_final() -> Vector2:
	for i in range(pendientes.size() - 1, -1, -1):
		if pendientes[i].tipo != Orden.Tipo.ATACAR:
			return pendientes[i].destino
	return ruta[-1] if se_mueve() else puesto
