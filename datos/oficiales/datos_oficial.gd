class_name DatosOficial
extends Resource
## Un comandante que se puede designar: qué atiende y cómo decide. Agregar uno es crear un .tres
## y sumarlo a la lista de su ejército (DatosFaccion.oficiales).

enum Rama { INFANTERIA, MECANIZADOS, AIRE }

@export var nombre: String
@export var rama := Rama.INFANTERIA
## Su carácter en una o dos palabras, y qué esperar de él.
@export var rasgo: String
@export var descripcion: String
## La simulación no lo usa.
@export var retrato: Texture2D
@export var costo := 80
## Segundos que lo piensa antes de contestar.
@export var respuesta := 3.0
## Cuánta más fuerza que el enemigo quiere juntar ahí antes de darse por servido.
@export var ventaja := 1.3
## Pelotones o vehículos que no manda a la primera: los guarda por si atacan por otro lado.
@export var guarda := 1
## Rodea al enemigo en lugar de llegar por donde ya están los que piden ayuda.
@export var flanquea := true
## Tapa con humo a los que quedan clavados.
@export var humo := true
## Suministros que no toca: son los del jugador.
@export var ahorro := 150
## El de mecanizados tira primero con morteros y obuses y luego manda vehículos. El de aire
## prefiere el helicóptero y los paracaidistas a las bombas.
@export var apoyo_primero := false
## No mete vehículos donde haya visto cohetes.
@export var teme_cohetes := false
## El de aire no gasta una bomba en algo que valga menos que esto.
@export var vale := 220.0
