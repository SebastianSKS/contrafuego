class_name ModeloUnidad
extends Node3D
## Lo que toda unidad visible debe saber hacer. Mira hacia -Z.

## La escena .glb hecha en Blender.
@export var figura: PackedScene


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


## Si está en una ventana a la vista: sus costales lo tapan sin que se transparente.
func asomar(_de_frente: bool) -> void:
	pass


## Murió: cae al suelo y ya no se actualiza más.
func caer() -> void:
	pass


## De dónde salen sus disparos, en coordenadas del mundo.
func boca_del_arma() -> Vector3:
	return global_position + Vector3.UP * 1.2
