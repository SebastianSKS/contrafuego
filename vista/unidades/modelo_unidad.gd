class_name ModeloUnidad
extends Node3D
## Lo que toda unidad visible debe saber hacer. Mira hacia -Z.

## La escena .glb hecha en Blender.
@export var figura: PackedScene

## Su arma tira de uno en uno: recarga tras cada disparo.
var tiro_a_tiro := false
## Hacia dónde voltea mientras dura un gesto. INF si a ningún lado en especial.
var mira_a := Vector2.INF


func pintar(_color_bando: Color) -> void:
	pass


## Velocidad en metros por segundo; 0 es quieto.
func animar(_velocidad: float, _delta: float) -> void:
	pass


## Si se agacha para cubrirse. Lo aplica poco a poco animar().
func agachar(_agachado: bool) -> void:
	pass


## Si tiene a quién disparar: levanta el arma.
func encarar(_con_blanco: bool) -> void:
	pass


## Hacia dónde apunta, en radianes del mundo. Solo le importa a quien tiene torreta.
func apuntar(_giro: float, _delta: float) -> void:
	pass


## Acaba de disparar: retroceso.
func disparar() -> void:
	pass


## Si está herido en el suelo o ya se levantó.
func tender(_herido: bool) -> void:
	pass


## Si se tira al suelo: lo tienen clavado donde no hay con qué cubrirse.
func tirarse(_en_el_suelo: bool) -> void:
	pass


## Si le están tirando: corre agachado.
func apurar(_le_tiran: bool) -> void:
	pass


## Segundos que dura el brinco que está dando, o 0 si no brinca.
func brincar(_dura: float) -> void:
	pass


## Lanza una granada hacia allá. Devuelve en cuántos segundos sale de su mano.
func lanzar(_hacia: Vector2) -> float:
	return 0.0


## Si está de rodillas atendiendo a un herido.
func atender(_atiende: bool) -> void:
	pass


## Si tira de un herido.
func arrastrar(_arrastra: bool) -> void:
	pass


## Si se rindió: de rodillas o, ya preso, caminando con las manos en la nuca.
func rendir(_rendido: bool) -> void:
	pass


## Si está manejando un dron.
func pilotar(_pilotando: bool) -> void:
	pass


## Si un ingeniero está trabajando.
func trabajar(_trabaja: bool) -> void:
	pass


## Si un camión va lleno.
func cargar(_lleno: bool) -> void:
	pass


## Si está en una ventana a la vista o va saliendo de un edificio: lo tapan los costales o la
## pared, sin que se vea su silueta a través.
func asomar(_de_frente: bool) -> void:
	pass


## La animación que lleva puesta, o nada.
func postura() -> StringName:
	return &""


## Murió: cae al suelo y ya no se actualiza más.
func caer(_empuje := Vector2.ZERO) -> void:
	pass


## De dónde salen sus disparos, en coordenadas del mundo.
func boca_del_arma() -> Vector3:
	return global_position + Vector3.UP * 1.2
