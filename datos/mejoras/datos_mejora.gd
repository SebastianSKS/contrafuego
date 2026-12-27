class_name DatosMejora
extends Resource
## Algo que se le compra a un edificio y se le queda. Agregar una es crear un .tres y
## ponerla en DatosEdificio.mejoras: lo que no se llene no cambia nada.

@export var nombre: String
## Qué gana, en una frase.
@export var descripcion := ""
## Su dibujo en la interfaz, y la pieza de arte/edificios/mejoras.glb que se ve junto al
## edificio. La simulación no los usa.
@export var icono: Texture2D
@export var pieza := ""
@export var costo := 100
## Segundos que tarda. Mientras, el edificio sigue trabajando.
@export var duracion := 20.0
## De estas, un edificio solo puede tener una.
@export var exclusiva := false

@export_group("Lo que cambia")
## Por cuánto se multiplica la rapidez con la que recluta o fabrica.
@export var rapidez := 1.0
## Rango con el que salen sus soldados: ver Escalafon.RANGOS.
@export var rango := 0
## Parte del daño que reciben el edificio y, siempre, los que salgan de él.
@export var dano_al_edificio := 1.0
@export var dano_a_los_que_salen := 1.0
## Por cuánto se multiplica lo que cura o repara, y a cuántos metros llega.
@export var servicio := 1.0
@export var radio := 1.0
## Cura a los soldados que estén a su lado, aunque no sea un hospital.
@export var cura := false
## Metros a los que ve, y por cuánto se multiplica dónde corta la señal de los drones.
@export var vision := 0.0
@export var interferencia := 1.0
## Camiones de más que le mandan de la retaguardia.
@export var camiones := 0
## Con qué dispara desde ahora. Un mortero se suma a lo que ya tenía.
@export var arma: DatosArma
@export var mortero: DatosArma
