class_name DatosEdificio
extends Resource
## Lo que distingue a un tipo de edificio. Agregar uno nuevo es crear un .tres.

@export var nombre: String
## Para qué sirve, en una frase.
@export var descripcion := ""
## Su retrato en la interfaz. La simulación no lo usa.
@export var icono: Texture2D
@export var vida := 1000.0
## Celdas que ocupa.
@export var tamano := Vector2i(5, 5)
## Metros de alto. Solo se usa para dibujar y para saber dónde se hizo clic.
@export var altura := 3.5
@export var costo := 0
## Segundos que tarda en construirse.
@export var duracion := 20.0
## Soldados que recluta, en el orden en que se muestran.
@export var recluta: Array[DatosUnidad]
## Terminado, devuelve vida a los demás edificios de su bando y a sí mismo.
@export var repara := false
## Terminado, devuelve vida a los soldados de su bando que estén cerca.
@export var cura := false
## Se levanta junto a un punto de suministro propio, aunque el resto de la base esté
## lejos. Solo se puede tener una a la vez.
@export var avanzada := false
## Gente fija que dispara sola. Con más de 0 es un fortín: ver Fortines.
@export var dotacion := 0
## Con qué disparan y la trinchera que cavan hasta la base avanzada.
@export var arma: DatosArma
@export var trinchera: DatosDefensa
## Si cae, su bando pierde la partida.
@export var es_nucleo := false
## Escena que lo representa. Su raíz hereda de ModeloEdificio. La simulación no la usa.
@export var modelo: PackedScene
