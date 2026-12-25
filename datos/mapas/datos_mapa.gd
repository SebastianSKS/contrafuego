class_name DatosMapa
extends Resource
## Un mapa dibujado con texto: cada carácter es una celda de 1 metro.
## Los símbolos válidos están en MapaSim.SIMBOLOS.

@export var nombre: String
@export var inicio_jugador: Vector2i
@export var inicio_enemigo: Vector2i
## Primera celda, arriba a la izquierda, del Puesto de Mando de cada bando.
@export var puesto_jugador: Vector2i
@export var puesto_enemigo: Vector2i
## Centro de cada punto de suministro.
@export var puntos_suministro: PackedVector2Array
@export var filas: PackedStringArray
