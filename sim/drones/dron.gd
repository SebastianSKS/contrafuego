class_name Dron
extends RefCounted
## Un dron en el aire. Lo mueve Vuelo.

var id: int
var bando: int
var datos: DatosDron
## Quien lo maneja. Si cae, el dron también.
var operador: int
var vida: float
var posicion: Vector2
var posicion_anterior: Vector2
var destino: Vector2
## Enemigo contra el que se va a estrellar, o 0.
var objetivo := 0
## Ticks que le quedan de batería.
var bateria: int
var regresa := false
## Hasta este tick el bando rival sabe dónde está.
var visto_hasta := -1
