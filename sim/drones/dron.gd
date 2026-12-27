class_name Dron
extends Volador
## Un dron en el aire. Lo mueve Vuelo.

var datos: DatosDron
## Quien lo maneja. Si cae, el dron también.
var operador: int
var destino: Vector2
## Enemigo contra el que se va a estrellar, o 0.
var objetivo := 0
## Ticks que le quedan de batería.
var bateria: int
var regresa := false
## Ticks que lleva dentro de la interferencia enemiga. Si por eso regresa, no vuelve a 0.
var cortado := 0
