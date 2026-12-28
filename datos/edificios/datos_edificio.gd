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
## Lo que sale de aquí. Los vehículos se piden uno por uno; los soldados, solo en escuadra.
@export var recluta: Array[DatosUnidad]
## Escuadras enteras. En la cola van después de los anteriores: la primera es recluta.size().
@export var escuadras: Array[DatosEscuadra]
## Terminado, devuelve vida a los demás edificios de su bando y a sí mismo.
@export var repara := false
## Terminado, devuelve vida a los soldados de su bando que estén cerca.
@export var cura := false
## Se levanta junto a un punto de suministro propio, aunque el resto de la base esté
## lejos. Hay un máximo, y cada una cuesta más que la anterior: ver Simulacion.costo().
@export var avanzada := false
## Metros desde sus muros en que corta la señal de los drones enemigos: ver Vuelo.
@export var interferencia := 0.0
## Metros a los que ve. Con 0, nada: solo ven los soldados.
@export var vision := 0.0
## Además de junto a la base, se puede levantar cerca de un punto propio.
@export var junto_a_punto := false
## Lo que se le puede comprar ya terminado.
@export var mejoras: Array[DatosMejora]
## Desde aquí manda el comandante de infantería. El de vehículos, desde un taller, y el del
## aire, desde el Puesto de Mando: ver Mando.rama_de().
@export var dirige_infanteria := false


## Celdas que ocupa con esos cuartos de vuelta.
func huella(giro: int) -> Vector2i:
	return Vector2i(tamano.y, tamano.x) if giro % 2 else tamano


## Si junto a él, ya terminado, se pueden levantar otros. Con fortines y torres se llegaría
## a la base enemiga de una en una.
func deja_construir() -> bool:
	return dotacion == 0 and not junto_a_punto
## Gente fija que dispara sola. Con más de 0 es un fortín o un búnker: ver Fortines.
@export var dotacion := 0
## Con qué disparan y la trinchera que cavan hasta la base avanzada.
@export var arma: DatosArma
@export var trinchera: DatosDefensa
## Cuántos como él puede tener un bando.
@export var maximo := 6
## Además de en la cadena, se puede levantar cerca del Puesto de Mando propio.
@export var junto_al_nucleo := false
## Parte del daño que les llega a los de adentro: de una bala, de un cohete, de lo que estalla
## encima o al lado y de una granada de mano, que puede entrar por la aspillera.
@export_range(0.0, 1.0) var de_bala := 0.25
@export_range(0.0, 1.0) var de_cohete := 0.6
@export_range(0.0, 1.0) var de_explosion := 0.6
@export_range(0.0, 1.0) var de_granada := 0.6
## Y parte del daño de una bala que recibe la obra.
@export_range(0.0, 1.0) var obra_a_balas := 0.25
## Si cae, su bando pierde la partida.
@export var es_nucleo := false
## Escena que lo representa. Su raíz hereda de ModeloEdificio. La simulación no la usa.
@export var modelo: PackedScene


## Si ese lugar se puede pedir: un soldado solo, no. Llega únicamente a completar su pelotón.
func se_pide(cual: int) -> bool:
	return cual >= recluta.size() or recluta[cual].es_vehiculo


## Lo que pide cada tecla, en orden: las escuadras o, si salen vehículos, los vehículos.
func primeros() -> Array:
	var solos := range(recluta.size()).filter(se_pide)
	return solos if solos else range(recluta.size(), opciones())


## Cuántas cosas distintas se le pueden pedir.
func opciones() -> int:
	return recluta.size() + escuadras.size()


## La escuadra que ocupa ese lugar, o null si es un soldado solo.
func escuadra(cual: int) -> DatosEscuadra:
	return escuadras[cual - recluta.size()] if cual >= recluta.size() else null


func miembros_de(cual: int) -> Array[DatosUnidad]:
	if cual >= recluta.size():
		return escuadra(cual).miembros
	return [recluta[cual]]


func costo_de(cual: int) -> int:
	return escuadra(cual).costo() if cual >= recluta.size() else recluta[cual].costo


func duracion_de(cual: int) -> float:
	return escuadra(cual).duracion() if cual >= recluta.size() else recluta[cual].duracion


func nombre_de(cual: int) -> String:
	return escuadra(cual).nombre if cual >= recluta.size() else recluta[cual].nombre
