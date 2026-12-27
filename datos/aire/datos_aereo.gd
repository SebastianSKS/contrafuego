class_name DatosAereo
extends Resource
## Un apoyo aéreo: se pide a un lugar del mapa, llega volando y se va. Con "bombas" pasa
## una vez y las suelta en fila; sin ellas se queda y dispara su arma.

@export var nombre: String
@export var descripcion := ""
## Su retrato en la interfaz.
@export var icono: Texture2D
@export var costo := 200
## Segundos entre un pedido y otro.
@export var espera := 150.0
@export var velocidad := 40.0
@export var vida := 150.0
## Parte del daño de una bala común que le llega. Lo antiaéreo pega completo.
@export var de_bala := 0.35
@export var vision := 30.0
## Metros sobre el suelo. Solo se usa para dibujar.
@export var altura := 14.0

@export_group("Bombardeo")
@export var bombas := 0
## Metros entre una y otra, y a la redonda de cada fuego.
@export var paso := 4.0
@export var radio := 4.5
## Lo que hace cada una al caer, y cada segundo el fuego que deja.
@export var golpe := 45.0
@export var quema := 22.0
## Segundos que arde.
@export var arde := 9.0
## Segundos que tarda en llegar desde que se pide: lo que hay para quitarse o derribarlo.
@export var aviso := 6.0

@export_group("Paracaidistas")
## Los que saltan, si el ejército no trae los suyos. Vacío si no lleva a nadie.
@export var soldados: Array[DatosUnidad] = []
## Metros entre uno y el siguiente, y segundos que tardan en tocar el suelo.
@export var entre_saltos := 3.0
@export var caida := 4.5

@export_group("Escolta")
## Segundos que se queda.
@export var estancia := 40.0
@export var arma: DatosArma

@export_group("")
## La escena .glb que lo representa. La simulación no la usa.
@export var modelo: PackedScene


func lleva_gente() -> bool:
	return not soldados.is_empty()


func es_helicoptero() -> bool:
	return arma != null
