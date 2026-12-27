class_name DatosDefensa
extends Resource
## Lo que distingue a una defensa que levanta el ingeniero. Agregar una nueva es
## crear un .tres y sumarla a DatosUnidad.defensas. Ninguna cierra el paso: así
## nadie puede quedar encerrado.

@export var nombre: String
@export_multiline var descripcion: String
## Su retrato en la interfaz.
@export var icono: Texture2D
## Metros que mide de largo. De ancho, todas miden uno.
@export var largo := 4
@export var costo := 15
## Segundos que tarda un ingeniero. Entre varios, menos.
@export var duracion := 6.0
## Daño de explosivos que aguanta. Con 0 no se destruye así.
@export var vida := 0.0
## Parte de su velocidad a la que se cruza. Con menos de 1, nadie se queda encima
## y los soldados la rodean si les conviene.
@export_range(0.1, 1.0) var freno := 1.0
## Lo mismo para cualquier vehículo que pase a menos de un metro, también los blindados.
@export_range(0.05, 1.0) var freno_vehiculos := 1.0
## Da cobertura baja a quien esté junto a ella.
@export var parapeto := false
## Cubre por los cuatro lados a quien esté dentro, también de explosiones.
@export var zanja := false
## Va por encima: no estorba en el suelo y puede compartir su lugar con otra defensa.
@export var techo := false
## Solo cabe encima de una trinchera propia ya terminada, y se va con ella.
@export var sobre_zanja := false
## Con sobre_zanja: parte del daño que cae de arriba que le llega a quien está debajo.
@export_range(0.0, 1.0) var deja_pasar := 1.0
## Para el primer dron enemigo que se lance sobre alguien que esté debajo, y se rompe.
@export var para_drones := false
## La deshace un blindado enemigo al pasarle por encima.
@export var aplastable := false
## Daño al estallar. Con más de 0 es un campo minado: el rival no lo ve hasta que
## un ingeniero suyo se acerca o alguien lo pisa.
@export var dano := 0.0
@export var dano_a_blindado := 0.0
@export var radio := 2.2
## Metros delante de lo que protege donde la pone la computadora.
@export var adelanto := 4.0
## Pieza de arte/entorno/entorno.glb que se repite en cada metro. Si además trae "_fondo",
## "_lado" y "_esquina", los tramos que se tocan se unen.
@export var pieza: String


func es_mina() -> bool:
	return dano > 0.0
