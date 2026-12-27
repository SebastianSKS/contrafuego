class_name DatosGranada
extends Resource
## Lo que un soldado lanza con la mano: una que estalla o una que suelta humo.

@export var nombre: String
## Metros a los que la lanza.
@export var alcance := 20.0
## Metros a la redonda que daña o que tapa.
@export var radio := 3.5
## Segundos que tarda en tener lista otra.
@export var recarga := 35.0
## Metros por segundo a los que vuela.
@export var velocidad := 14.0
## Segundos que tarda en estallar tras caer.
@export var mecha := 0.9
## Segundos que dura su humo. Con 0, estalla.
@export var humo := 0.0
@export var dano := 75.0
## Por cuánto se multiplica el daño, igual que en DatosArma.
@export var contra_edificios := 0.2
@export var contra_casas := 0.2
@export var contra_vehiculos := 0.15
@export_range(0.0, 1.0) var supresion := 0.6
