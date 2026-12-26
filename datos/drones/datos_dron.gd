class_name DatosDron
extends Resource

@export var nombre: String
## Metros por segundo al vigilar y al lanzarse contra alguien.
@export var velocidad := 14.0
@export var velocidad_ataque := 17.0
## Metros a los que descubre enemigos. Nada los tapa: mira desde arriba.
@export var vision := 26.0
## Metros que se puede alejar de su operador.
@export var alcance := 70.0
@export var vida := 20.0
## Segundos en el aire antes de regresar.
@export var bateria := 45.0
## Segundos para volver a volar tras regresar entero, y para armar otro si se perdió.
@export var recarga := 15.0
@export var reposicion := 45.0
@export var dano := 100.0
## Por cuánto se multiplica el daño contra vehículos.
@export var contra_vehiculos := 3.0
## Metros que alcanza la explosión. En la orilla hace la mitad del daño.
@export var radio := 2.5
## La escena .glb que lo representa. La simulación no la usa.
@export var modelo: PackedScene
