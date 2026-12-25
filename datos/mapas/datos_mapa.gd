class_name DatosMapa
extends Resource
## Un mapa dibujado con texto: cada carácter es una celda de 1 metro.
## Los símbolos válidos están en MapaSim.SIMBOLOS.

@export var nombre: String
@export var inicio_jugador: Vector2i
@export var inicio_enemigo: Vector2i
@export var filas: PackedStringArray
