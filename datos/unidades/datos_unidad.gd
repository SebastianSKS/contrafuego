class_name DatosUnidad
extends Resource
## Lo que distingue a un tipo de unidad. Agregar uno nuevo es crear un .tres.

@export var nombre: String
@export var nombre_plural: String
## Metros por segundo.
@export var velocidad := 4.0
## Espacio que ocupa, en metros desde su centro.
@export var radio := 0.35
@export var vida := 100.0
## Metros a los que descubre enemigos, si nada los tapa.
@export var vision := 42.0
@export var arma: DatosArma
@export var costo := 50
## Segundos que tarda en reclutarse.
@export var duracion := 8.0
## Si puede tomar puntos de suministro. Los demás solo estorban al rival.
@export var captura := false
## Escena que la representa. Su raíz hereda de ModeloUnidad. La simulación no la usa.
@export var modelo: PackedScene
