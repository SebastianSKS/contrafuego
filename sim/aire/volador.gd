class_name Volador
extends RefCounted
## Lo que tiene en común todo lo que vuela: se ve, se le tira y se derriba.

var id: int
var bando: int
var vida: float
var posicion: Vector2
var posicion_anterior: Vector2
## Hasta este tick el bando rival sabe dónde está.
var visto_hasta := -1
