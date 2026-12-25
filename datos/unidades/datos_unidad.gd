class_name DatosUnidad
extends Resource
## Lo que distingue a un tipo de unidad. Agregar uno nuevo es crear un .tres.

@export var nombre: String
@export var nombre_plural: String
## Metros por segundo.
@export var velocidad := 4.0
## Espacio que ocupa, en metros desde su centro.
@export var radio := 0.35
## Escena que la representa. Su raíz hereda de ModeloUnidad. La simulación no la usa.
@export var modelo: PackedScene
